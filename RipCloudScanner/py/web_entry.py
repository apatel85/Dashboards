"""Bridge between the browser page (Pyodide) and the replica engine. The page fetches Schwab bars and hands
them over as compact arrays; this module turns them into the same pandas frames data.load_parquet() gives the
command-line tools, runs tabs.run_all / tabs.regime, and returns plain JSON. One engine for both."""
import json, math
import numpy as np
import pandas as pd
from data import ET
import tabs, tv

COLS = ["Open", "High", "Low", "Close", "Volume"]
_store = {"m1": {}, "m5": {}, "d1": {}}

def _frame(rows, daily=False):
    """rows: [[epoch_ms, o, h, l, c, v], ...] -> DataFrame indexed in ET."""
    if not rows:
        return pd.DataFrame(columns=COLS)
    df = pd.DataFrame(rows, columns=["ts"] + COLS)
    # int64 first: float milliseconds lose nanosecond exactness and would put bars at 09:30:00.000000128
    idx = pd.to_datetime(df["ts"].astype("int64"), unit="ms", utc=True).dt.tz_convert(ET)
    if daily:
        idx = idx.dt.normalize()
    out = df[COLS].astype(float)
    out.index = pd.DatetimeIndex(idx)
    out = out[~out.index.duplicated(keep="last")].sort_index()
    return out

def set_bars(payload):
    """payload (JSON string): {ticker: {"m1": rows, "m5": rows, "d1": rows}}; replaces those tickers' frames."""
    p = json.loads(payload) if isinstance(payload, str) else payload
    for t, d in p.items():
        for k in ("m1", "m5", "d1"):
            if k in d and d[k] is not None:
                _store[k][t] = _frame(d[k], daily=(k == "d1"))
    return len(p)

def set_flat(ticker, kind, arr):
    """Fast path for the page: arr is a flat Float64Array [ts, o, h, l, c, v, ts, ...] for one ticker and one of
    m1 / m5 / d1 (the page stores Schwab 30-minute RTH bars in the m5 slot; _hourly only resamples them to 1H)."""
    a = np.asarray(arr.to_py() if hasattr(arr, "to_py") else arr, dtype=float).reshape(-1, 6)
    _store[kind][ticker] = _frame(a.tolist(), daily=(kind == "d1"))
    return len(a)

def clear():
    for k in _store:
        _store[k].clear()

def drop(tickers):
    for t in json.loads(tickers):
        for k in _store:
            _store[k].pop(t, None)

def _clean(v):
    if v is None:
        return None
    if isinstance(v, float):
        return None if math.isnan(v) or math.isinf(v) else v
    if hasattr(v, "item"):
        return _clean(v.item())
    if isinstance(v, (pd.Timestamp,)):
        return v.isoformat()
    return v

def run(asof_iso=None):
    asof = pd.Timestamp(asof_iso).tz_convert(ET) if asof_iso else pd.Timestamp.now(tz=ET)
    asof = asof.floor("min")
    m1 = {t: df for t, df in _store["m1"].items() if len(df)}
    out = tabs.run_all(m1, _store["m5"], _store["d1"], asof)
    reg = tabs.regime(m1, asof)
    res = {}
    for k, df in out.items():
        if df is None or len(df) == 0:
            res[k] = []
            continue
        df = tv.add_column(df)
        res[k] = [{c: _clean(v) for c, v in r.items()} for r in df.to_dict(orient="records")]
    return json.dumps({"asof": asof.isoformat(), "regime": {"name": reg[0], "detail": reg[1]},
                       "tabs": res, "specs": tabs.TAB_SPECS, "order": tabs.TABS + ["top_plays"],
                       "tickers": len(m1)})
