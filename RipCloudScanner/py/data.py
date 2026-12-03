"""Market data. Yahoo Finance (yfinance, free, ~15 min delayed) is always loaded: 1-minute bars incl. pre/post
market (Yahoo keeps ~7 days), 5-minute RTH bars (60 days) for the RVOL pace baseline, and daily bars for ATR /
prior-day levels. When SCHWAB_PROXY_KEY is set, live Schwab 1-minute (extended hours) and daily bars from the
TradeDesk Schwab proxy replace Yahoo's for every ticker Schwab serves; Yahoo stays as the fallback."""
import os, time
import pandas as pd

ET = "America/New_York"

def _split(df, tickers):
    out = {}
    if df is None or df.empty:
        return out
    if isinstance(df.columns, pd.MultiIndex):
        for t in tickers:
            if t in df.columns.get_level_values(0):
                d = df[t].dropna(how="all")
                if not d.empty:
                    out[t] = d
    else:
        out[tickers[0]] = df.dropna(how="all")
    for t, d in out.items():
        idx = d.index
        d.index = idx.tz_convert(ET) if idx.tz is not None else idx.tz_localize(ET)
    return out

def load(tickers, chunk=60):
    import yfinance as yf   # imported here so the browser build (Pyodide, no yfinance) can import this module
    m1, m5, d1 = {}, {}, {}
    for i in range(0, len(tickers), chunk):
        c = tickers[i:i + chunk]
        kw = dict(group_by="ticker", auto_adjust=False, progress=False, threads=True)
        m1.update(_split(yf.download(c, period="7d", interval="1m", prepost=True, **kw), c))
        m5.update(_split(yf.download(c, period="60d", interval="5m", prepost=False, **kw), c))
        d1.update(_split(yf.download(c, period="6mo", interval="1d", **kw), c))
    return m1, m5, d1

# ---- Schwab via the TradeDesk proxy (read-only market data) ----
# The proxy is TradeDesk's Supabase Edge Function. A server-side job authenticates with the
# x-schwab-proxy-key header (GitHub secret SCHWAB_PROXY_KEY, never committed). The function URL and the
# Supabase anon key below are public values (the same ones TradeDesk/CloudScanner ship in the browser);
# the anon key only satisfies Supabase's gateway JWT check.
SCHWAB_PROXY_URL = os.environ.get(
    "SCHWAB_PROXY_URL", "https://iknfvddnevudpjtyxkbh.supabase.co/functions/v1/schwab-market-data")
SUPABASE_ANON_KEY = os.environ.get("SUPABASE_ANON_KEY") or (
    "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImlrbmZ2ZGRuZXZ1ZHBqdHl4a2JoIiwicm9sZSI6"
    "ImFub24iLCJpYXQiOjE3NzczMzMwNzQsImV4cCI6MjA5MjkwOTA3NH0.Ry5ggZ5kH9lfGFpv5zfkJoZeITvneukMRV7H0yUMtwE")
SCHWAB_PACE_S = 0.6          # ~100 requests/min, under Schwab's 120 non-order requests/min per app
SCHWAB_M1_DAYS = 10          # calendar days of 1-minute history (covers the 7 Yahoo keeps)

class SchwabReauth(Exception):
    """The proxy answered 503 {"status":"reauth_needed"}: the Schwab refresh token (hard 7-day clock) expired."""

def _schwab_symbol(t):
    t = t.strip().upper()
    if t.startswith("^"):
        t = "$" + t[1:]
    return {"BRK-B": "BRK/B", "BF-B": "BF/B"}.get(t, t)

class SchwabProxy:
    def __init__(self, key, session=None, pace=SCHWAB_PACE_S):
        import requests
        self.key, self.s, self.pace, self._last = key, session or requests.Session(), pace, 0.0
        self.calls, self.use_bearer = 0, False

    def get(self, params):
        for attempt in range(3):
            wait = self.pace - (time.monotonic() - self._last)
            if wait > 0:
                time.sleep(wait)
            h = {"x-schwab-proxy-key": self.key, "apikey": SUPABASE_ANON_KEY}
            if self.use_bearer:
                h["Authorization"] = f"Bearer {SUPABASE_ANON_KEY}"
            self._last = time.monotonic()
            self.calls += 1
            r = self.s.get(SCHWAB_PROXY_URL, params=params, headers=h, timeout=30)
            if r.status_code == 401 and not self.use_bearer:
                self.use_bearer = True          # gateway wants a JWT alongside the proxy key
                continue
            if r.status_code == 503:
                try:
                    if r.json().get("status") == "reauth_needed":
                        raise SchwabReauth()
                except ValueError:
                    pass
            if r.status_code == 429 or r.status_code >= 500:
                time.sleep(2 * (attempt + 1))
                continue
            if r.status_code in (401, 403):
                raise PermissionError(f"Schwab proxy refused the key (HTTP {r.status_code})")
            r.raise_for_status()
            return r.json()
        raise RuntimeError(f"Schwab proxy kept failing for {params.get('history') or params}")

    def history(self, ticker, **p):
        j = self.get({"history": _schwab_symbol(ticker), **{k: str(v) for k, v in p.items()}})
        rows = [c for c in (j or {}).get("candles", []) if isinstance(c.get("close"), (int, float)) and c.get("datetime")]
        if not rows:
            return pd.DataFrame()
        df = pd.DataFrame(rows)
        idx = pd.to_datetime(df["datetime"], unit="ms", utc=True).dt.tz_convert(ET)
        out = pd.DataFrame({"Open": df["open"].values, "High": df["high"].values, "Low": df["low"].values,
                            "Close": df["close"].values, "Volume": df["volume"].fillna(0).values},
                           index=pd.DatetimeIndex(idx, name=None)).sort_index()
        return out[~out.index.duplicated(keep="last")]

def load_schwab(tickers, key, proxy=None, now=None):
    """Live Schwab bars per ticker: m1 = 1-minute incl. extended hours for the last SCHWAB_M1_DAYS (explicit
    start/end so today's partial session is included), d1 = 1 year of daily bars. Returns (m1, d1, status)."""
    px = proxy or SchwabProxy(key)
    now = now or pd.Timestamp.now(tz=ET)
    start = (now.normalize() - pd.Timedelta(days=SCHWAB_M1_DAYS))
    m1, d1, failed, status = {}, {}, [], "ok"
    for t in tickers:
        try:
            a = px.history(t, frequencyType="minute", frequency=1, startDate=int(start.timestamp() * 1000),
                           endDate=int(now.timestamp() * 1000), needExtendedHoursData="true")
            b = px.history(t, periodType="year", period=1, frequencyType="daily", frequency=1)
        except SchwabReauth:
            status = "reauth_needed"
            break
        except PermissionError as e:
            status = f"refused: {e}"
            break
        except Exception:
            failed.append(t)
            continue
        if not a.empty:
            m1[t] = a
        if not b.empty:
            # Schwab daily bars are stamped at midnight ET of the session date.
            b.index = b.index.normalize()
            d1[t] = b
    return m1, d1, {"status": status, "tickers_m1": len(m1), "tickers_d1": len(d1), "failed": failed, "calls": px.calls}

def load_best(tickers, key=None, now=None):
    """Yahoo for everything, then Schwab live bars over the top wherever Schwab served them."""
    m1, m5, d1 = load(tickers)
    key = key if key is not None else os.environ.get("SCHWAB_PROXY_KEY", "")
    info = {"m1": "yahoo", "schwab": None}
    if not key:
        info["schwab"] = {"status": "no key (SCHWAB_PROXY_KEY not set)"}
        return m1, m5, d1, info
    now = now or pd.Timestamp.now(tz=ET)
    sm1, sd1, st = load_schwab(tickers, key, now=now)
    info["schwab"] = st
    today = now.date()
    for t, df in sm1.items():
        m1[t] = df
        if t in sd1:
            d1[t] = sd1[t]
        elif t in d1:
            # Yahoo's (delayed) today bar would rescale Schwab's live 1m volume in pace_rvol, so drop it.
            d1[t] = d1[t][d1[t].index.date < today]
    if sm1:
        info["m1"] = "schwab" if len(sm1) >= len(m1) else "mixed"
    return m1, m5, d1, info

def save_cache(path, m1, m5, d1):
    import pickle
    with open(path, "wb") as f:
        pickle.dump((m1, m5, d1), f)

def load_cache(path):
    import pickle
    with open(path, "rb") as f:
        return pickle.load(f)

# ---- parquet snapshot (what the GitHub Actions job writes to the `data` branch) ----
def _frames_to_long(d):
    parts = []
    for t, df in d.items():
        x = df[["Open", "High", "Low", "Close", "Volume"]].copy()
        x["ticker"] = t
        parts.append(x)
    out = pd.concat(parts) if parts else pd.DataFrame()
    out.index.name = "ts"
    return out.reset_index()

def _long_to_frames(df):
    out = {}
    for t, g in df.groupby("ticker"):
        g = g.drop(columns="ticker").set_index("ts").sort_index()
        g.index = pd.DatetimeIndex(g.index).tz_convert(ET)
        out[t] = g
    return out

def save_parquet(folder, m1, m5, d1):
    import os
    os.makedirs(folder, exist_ok=True)
    for name, d in (("m1", m1), ("m5", m5), ("d1", d1)):
        _frames_to_long(d).to_parquet(f"{folder}/{name}.parquet", index=False)

def load_parquet(folder):
    return tuple(_long_to_frames(pd.read_parquet(f"{folder}/{n}.parquet")) for n in ("m1", "m5", "d1"))
