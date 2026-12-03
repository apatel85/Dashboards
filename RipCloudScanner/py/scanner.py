"""Replica of the "CLOUD HIGHS" scan on Ripster's TENET desk (v3), as seen on his X stream 2026-12-02.

Stream text: "Price above every cloud and pressing the RTH high. Sorted by pace RVol. 1.5x and a[bove = HIGH VOL]"
Footer: "EMA: HL2". State column is "10M STATE", so clouds are 10-minute EMA clouds on hl2.
Every threshold below marked INFERRED was fitted to what the stream showed and should be re-checked
with compare.py as more observations are logged.
"""
import argparse, datetime as dt, json, sys, time
import numpy as np
import pandas as pd

import universe
from data import ET, load

P = dict(
    clouds=[(5, 12), (8, 9), (34, 50)],   # Ripster script defaults shown (72/89, 180/200 are off by default)
    eth_in_ema=True,          # Ripster keeps pre/after-hours on his 10m charts (TENET rules PDF)
    press_tol_atr=0.12,       # INFERRED: price within this many daily ATRs of the RTH high counts as "pressing"
                              #   (every listed name was <= 0.115 ATR off the high, 3 snapshots 2026-12-02)
    ran_atr=0.15,             # INFERRED: FRESH seen up to +0.07 ATR past T, RAN from +0.23 ATR (Gap & Go 11:00)
    offside_atr=-0.04,        # INFERRED: FRESH seen down to -0.02 ATR, OFFSIDE at -0.07 ATR (TGT)
    t_lag_min=3,              # FITTED: T is the close of the newest 10m bar that closed at least this many
                              #   minutes ago (13:02 used the 12:40 bar, 13:06 and 13:10 used the 12:50 bar)
    wait_dtr_pct=90.0,        # INFERRED: GO rows showed DTR <= 86%, WAIT rows >= 92% ("ATR x% used")
    wait_on_offside=False,    # every OFFSIDE row seen in Cloud Highs was also over 90% ATR, so untested
    high_vol_rvol=1.5,        # stream: "1.5x and a..." + HIGH VOL badge on 1.51x and 1.70x
    rvol_days=20,             # FITTED: pace RVOL = today's volume / (20-day avg daily volume x share of session
                              #   elapsed); matches the stream to within ~1% on most names
    atr_len=14,               # Wilder ATR(14) on daily bars (TradingView default)
)

def ema(s, n):
    return s.ewm(span=n, adjust=False).mean()

def to10(m1):
    """1m -> 10m bars anchored on the clock (9:30, 9:40 ...), like TradingView."""
    o = m1.resample("10min", label="left", closed="left", origin="start_day")
    b = pd.DataFrame({"Open": o["Open"].first(), "High": o["High"].max(), "Low": o["Low"].min(),
                      "Close": o["Close"].last(), "Volume": o["Volume"].sum()}).dropna(subset=["Close"])
    return b

def rth(df):
    t = df.index.time
    return df[(t >= dt.time(9, 30)) & (t < dt.time(16, 0))]

def premarket(df):
    t = df.index.time
    return df[(t >= dt.time(4, 0)) & (t < dt.time(9, 30))]

def wilder_atr(d, n):
    pc = d["Close"].shift()
    tr = pd.concat([d["High"] - d["Low"], (d["High"] - pc).abs(), (d["Low"] - pc).abs()], axis=1).max(axis=1)
    return tr.ewm(alpha=1 / n, adjust=False).mean()

def pace_rvol(m1, d1, asof):
    """FITTED: today's RTH volume so far / (average daily volume over the prior N sessions x fraction of the
    6.5h session elapsed). Yahoo's 1-minute volume is inflated for some names (TSLA, PG, NOC), so the 1m
    cumulative is rescaled to Yahoo's daily volume for that day."""
    day = asof.date()
    x = rth(m1[m1.index.date == day])
    if x.empty:
        return np.nan
    dd = d1[d1.index.date < day]["Volume"].tail(P["rvol_days"])
    adv = dd.mean() if len(dd) else np.nan
    full = x["Volume"].sum()
    dv = d1[d1.index.date == day]["Volume"]
    # Only ever scale DOWN: after the close Yahoo's daily bar includes the closing auction and late prints,
    # which the 1m bars don't, so scaling up overstates RVOL (ADP 0.78 vs 0.40 on the stream).
    corr = min(1.0, float(dv.iloc[-1]) / full) if len(dv) and full > 0 and dv.iloc[-1] > 0 else 1.0
    cum = x[x.index <= asof]["Volume"].sum() * corr
    el = (asof - asof.normalize() - pd.Timedelta(hours=9, minutes=30)) / pd.Timedelta(minutes=390)
    el = min(1.0, max(el, 1 / 390))
    return cum / (adv * el) if adv and adv > 0 else np.nan

def evaluate(t, m1, m5, d1, asof):
    m1_full = m1
    m1 = m1[m1.index <= asof]
    if m1.empty or m1.index[-1].date() != asof.date():
        return None
    day = asof.date()
    today = m1[m1.index.date == day]
    tr_ = rth(today)
    if tr_.empty:
        return None
    price = float(m1["Close"].iloc[-1])

    # 10-minute hl2 EMA clouds (the forming bar is included, like a live TradingView chart)
    src_bars = to10(m1 if P["eth_in_ema"] else rth(m1))
    hl2 = (src_bars["High"] + src_bars["Low"]) / 2
    e = {n: float(ema(hl2, n).iloc[-1]) for pair in P["clouds"] for n in pair}
    cloud_top = max(e.values())
    above_all = price > cloud_top

    # daily context (completed days before today)
    dd = d1[d1.index.date < day]
    if len(dd) < P["atr_len"] + 1:
        return None
    atr = float(wilder_atr(dd, P["atr_len"]).iloc[-1])
    pdh, pdl, pdc = float(dd["High"].iloc[-1]), float(dd["Low"].iloc[-1]), float(dd["Close"].iloc[-1])

    hod, lod = float(tr_["High"].max()), float(tr_["Low"].min())
    pm = premarket(today)
    pmh = float(pm["High"].max()) if not pm.empty else np.nan
    open_ = float(tr_["Open"].iloc[0])

    # "pressing the RTH high": price within press_tol daily ATRs of today's RTH high
    pressing = (hod - price) / atr <= P["press_tol_atr"]
    if not (above_all and pressing):
        return None
    # Trigger T = close of the newest 10m bar the desk had at this time (bar closed >= t_lag_min ago)
    b10 = rth(to10(today))
    done = b10[b10.index + pd.Timedelta(minutes=10 + P["t_lag_min"]) <= asof]
    T = float(done["Close"].iloc[-1]) if not done.empty else open_
    from_T_atr = (price - T) / atr

    dtr_pct = 100 * (hod - lod) / atr
    inside_day = hod <= pdh and lod >= pdl
    under_pmh = (not np.isnan(pmh)) and price < pmh
    bull = [not inside_day, not under_pmh, price > max(e[34], e[50])]   # INFERRED third condition
    if inside_day:
        grade, cond = "C", "INSIDE DAY · CHOP"
    elif under_pmh:
        grade, cond = "A", "CHOP RANGE"
    else:
        grade, cond = ("A+" if all(bull) else "A"), f"BULL COND {sum(bull)}/3"
    offside = from_T_atr < P["offside_atr"]
    rv = pace_rvol(m1_full, d1, asof)
    status = "WAIT" if (dtr_pct >= P["wait_dtr_pct"] or (offside and P["wait_on_offside"])) else "GO"

    # next magnet: nearest level above price
    mags = {"PDH": pdh, "PMH": pmh, "100% Daily ATR": pdc + atr, "Psych": float(np.ceil(price / 5) * 5)}
    above = {k: v for k, v in mags.items() if v == v and v > price}
    mag = min(above.items(), key=lambda kv: kv[1]) if above else ("", np.nan)

    return dict(ticker=t, theme=universe.theme_of(t), status=status, grade=grade, cond=cond,
                price=round(price, 2), chg_pct=round(100 * (price / pdc - 1), 2),
                gap_pct=round(100 * (open_ / pdc - 1), 2),
                pmh_dist_pct=round(100 * (price / pmh - 1), 2) if pmh == pmh else None,
                trigger=round(T, 2), from_T_pct=round(100 * (price / T - 1), 2), from_T_atr=round(from_T_atr, 2),
                setup="OFFSIDE" if offside else ("RAN" if from_T_atr >= P["ran_atr"] else "FRESH"), rvol=round(rv, 2) if rv == rv else None,
                high_vol=bool(rv == rv and rv >= P["high_vol_rvol"]), dtr_pct=round(dtr_pct), atr=round(atr, 2),
                magnet=mag[0], magnet_px=round(mag[1], 2) if mag[1] == mag[1] else None,
                cloud_top=round(cloud_top, 2))

EXCLUDE = {"SPY", "QQQ", "IWM", "DIA", "VIXY"}   # index proxies sit in the header, not in the scans

def scan(m1, m5, d1, asof, tickers=None):
    rows = []
    for t in (tickers or [t for t in m1 if t not in EXCLUDE]):
        if t not in m1:
            continue
        try:
            r = evaluate(t, m1[t], m5.get(t, pd.DataFrame()), d1.get(t, pd.DataFrame()), asof)
        except Exception as ex:  # one bad ticker shouldn't kill the scan
            print(f"[{t}] {ex}", file=sys.stderr); r = None
        if r:
            rows.append(r)
    df = pd.DataFrame(rows)
    if df.empty:
        return df
    df["_rv"] = df["rvol"].fillna(-1)
    df = df.sort_values(["status", "_rv"], ascending=[True, False]).drop(columns="_rv")  # GO first, then WAIT
    return df

def show(df, asof):
    print(f"\nCLOUD HIGHS (replica) {asof:%Y-%m-%d %H:%M} ET  ·  {sum(df.status=='GO') if len(df) else 0} GO · {sum(df.status=='WAIT') if len(df) else 0} WATCH")
    if len(df):
        cols = ["status", "ticker", "theme", "price", "chg_pct", "grade", "cond", "setup", "trigger", "from_T_pct", "rvol", "dtr_pct", "magnet", "magnet_px"]
        print(df[cols].to_string(index=False))

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--asof", help='replay a past time, e.g. "2026-12-02 13:06" (ET); uses Yahoo 1m history (~7 days)')
    ap.add_argument("--live", action="store_true", help="re-scan every --every seconds")
    ap.add_argument("--every", type=int, default=60)
    ap.add_argument("--out", default="replica_log.jsonl")
    a = ap.parse_args()
    tks = universe.tickers()
    while True:
        m1, m5, d1 = load(tks)
        asof = pd.Timestamp(a.asof, tz=ET) if a.asof else pd.Timestamp.now(tz=ET).floor("min")
        df = scan(m1, m5, d1, asof)
        show(df, asof)
        with open(a.out, "a") as f:
            f.write(json.dumps({"et": f"{asof:%Y-%m-%d %H:%M}", "rows": df.to_dict("records")}, default=str) + "\n")
        if not a.live:
            break
        time.sleep(a.every)

if __name__ == "__main__":
    main()
