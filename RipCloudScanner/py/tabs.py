"""Replicas of the other tabs on Ripster's TENET desk (v3), as seen on his X stream 2026-12-02.

Each tab's rule comes from its header text on the stream (quoted in TAB_SPECS), plus what the rows showed.
Anything not readable on the stream is marked INFERRED or GUESS:
  INFERRED = fitted to rows seen on the stream; GUESS = no header text or rows seen, only the tab name.
Ripster said on the stream that the desk is "still testing phase" and will "take few weeks to perfect";
the Gap & Crap header changed between 10:59 and 11:45 ET that day, so expect drift.

All clouds are hl2 EMA pairs. 10m clouds include pre/after-hours bars (TENET rules); 1H and daily clouds are
built from RTH bars. The desk judges state on the latest CLOSED 10m bar (see scanner.P["t_lag_min"]).
"""
import argparse, datetime as dt, json, os, sys
import numpy as np
import pandas as pd

import universe
import tv
from data import ET
from scanner import P, ema, to10, rth, premarket, wilder_atr, pace_rvol, EXCLUDE
import scanner as cloud_highs

TAB_SPECS = {
    "gap_go": "Opening gap of at least 2% still over PMH and the 10m 5/12, with pace RVol at le[ast ...] (shorts mirror)",
    "gap_crap": "Gapped up at least 2%. The latest closed 10m bar is under the 10m 5/12 and u[nder the 34/50] (11:45 version)",
    "gap_crap_v1": "Mirror of Gap & Go: a 2% gap that lost PMH or PML and is through the 10m 5/12 (10:59 version)",
    "gap_down_fade": "Gapped down at least 2%. The latest closed 10m bar is under the 10m 5/12 and u[nder the 34/50]",
    "curls_512": "Fresh 10m 5/12 curl, hold, or break from today (from the Flow + Curls header)",
    "fail_512": "GUESS: 5/12 BREAK DOWN (close back under the 10m 5/12) under the 34/50, as the Live Feed names it",
    "fade_512": "GUESS: 5/12 FADE (10m 5 EMA crosses under the 12, cloud turns red), as the Live Feed names it",
    "holds_512": "C18/C19 pullback holds, plus a long that is live over both the 10m 5/12 and the 10m 3[4/50] (C2, C5)",
    "reclaim_3450": "GUESS: latest closed 10m bar crosses back over (or under) the 10m 34/50 cloud",
    "mtf_setups": "Higher-timeframe curl, hold, reclaim & bounce across 1H 34/50 · D 5/12 · D 20/21 · D [50/55]",
    "cloud_highs": "Price above every cloud and pressing the RTH high. Sorted by pace RVol. 1.5x and a[bove = HIGH VOL]",
    "ten_am": "UNTESTED, from the 10 AM Rule lesson: 10:00-10:30 flag breakout, bear flag breakdown, rejection short, B- curl reversal",
    "mtf_magnets": "Next target in the trade direction is still an MTF cloud (1H 34/50, D 20/21, or D 50/55)",
    "atr_movers": "UNTESTED, from the ATR and RVol lesson: moved at least 1 daily ATR from the prior close; flags 'extended' at full ATR",
    "day2": "UNTESTED, from the Day 2/Day 3 lesson: big range/gap day with RVol >= 1.5 in the last 3 sessions, 4 setups by direction",
    "after_hours": "UNTESTED GUESS: post-market move of at least 3% from the 16:00 close, with the extended-hours 10m 5/12 state",
    "top_plays": "GUESS: A+ GO names that show up in two or more scans on the same side",
    "runner_flow": "UNTESTED, from the 4 Rules lesson: hold while 10m candles ride the 5/12, exit on a close through it (flow needs an options feed)",
    "gap_down_reversal": "UNTESTED, from the Repeatable Setups lesson: a 2% gap down that reclaims the prior close",
    "prev_day_levels": "UNTESTED, from the Repeatable Setups lesson: previous-day-high breakout longs and previous-day-low shorts",
    "session_setups": "UNTESTED, from the Repeatable Setups lesson: midday curls / bear flags (11:30-2:00) and power hour curls (3:00-4:00)",
}

T = dict(
    gap_pct=2.0,              # header: "at least 2%"; HIMS at exactly -2.00% was listed (inclusive)
    gap_go_rvol=1.0,          # INFERRED: header is cut at "pace RVol at le..."; every Gap & Crap GO row was >= 1.06x
    atr_wait_pct=90.0,        # same ATR-used WAIT as Cloud Highs; Gap Down & Fade showed MDB WAIT "ATR 142% used"
    fresh_bars=3,             # INFERRED: a 10m event stays "fresh" for this many closed bars
    curl_lookback_bars=40,    # Flow + Curls showed events up to ~80 minutes old (SNOW 14:10 at 15:27)
    atr_mover_mult=1.0,       # GUESS
    day2_atr_mult=1.5,        # GUESS
    day2_pct=5.0,             # GUESS
    ah_pct=3.0,               # GUESS
    mtf_src="close",          # FITTED: daily CURL tags (NFLX, NVDA, PG) match close-based EMAs, not hl2
    mtf_curl="slope",         # FITTED: CURL = the fast EMA turning (slope changes sign), not a 5-over-12 cross
    mtf_reclaim_days=5,       # FITTED: PLTR/AMD/SMCI showed RECLAIM days after the close crossed over
    gap_go_list_rvol=True,    # INFERRED: a gapper below the RVol floor is not listed at all; WATCH reasons on the stream never name RVol
    curl_kinds=("Curl up",),  # FITTED to sidebar counts: 5/12 Curls showed longs only (12-16 long / 0 short) on a chop day
    curl_fresh_bars=6,        # FITTED to sidebar counts (9-11 vs 12-16 long): only curls from the last hour
    reclaim_fresh_bars=1,     # FITTED to sidebar counts: 34/50 Reclaim showed 0-3 per side
    reclaim_from_bars=3,      # slight fit (still 3-6x too many): if > 0, a reclaim must come from a close on the far side of the whole cloud within this many bars
    top_min_scans=3,
    top_min_rvol=1.5,         # GUESS: Top Plays also need HIGH VOL (pace RVol >= 1.5); stream showed 0-2 names
    day2_rvol=1.5,            # SOURCE: Day 2/Day 3 lesson, "high relative volume (above about 1.5)"
    day2_max_day=3,           # SOURCE: Day 2/Day 3 lesson, "After day three, most cases I remove the stock"
    runner_min_bars=3,        # GUESS: a "runner" has ridden the 10m 5/12 for at least this many closed bars today
    ten_am_spike_atr=0.5,     # GUESS: "large open spike" for the 10 AM flag = open-to-high of at least 0.5 daily ATR
    mtf_touch=0.005,          # FITTED (small gain): today's low within 0.5% of the cloud top counts as a HOLD
    curl10="slope",           # 10m "5/12 CURL" tag inside MTF Setups: "cross" (5 over 12) or "slope" (5 EMA turns)
    curl10_bars=12,           # FITTED: 10m 5 EMA turned within the last 12 closed bars (2 hours)            # how close today's low must come to the cloud top to count as a HOLD
)

# ---------------------------------------------------------------- per-ticker context

def _hourly(m5, m1, asof):
    """1H RTH bars anchored at 9:30 (TradingView RTH session), from 60 days of 5m bars plus today's 1m bars."""
    day = asof.date()
    hist = rth(m5[m5.index.date < day]) if len(m5) else pd.DataFrame()
    tod = rth(m1[(m1.index.date == day) & (m1.index <= asof)])
    x = pd.concat([hist[["Open", "High", "Low", "Close", "Volume"]] if len(hist) else hist, tod[["Open", "High", "Low", "Close", "Volume"]]])
    if x.empty:
        return x
    o = x.resample("60min", label="left", closed="left", offset="30min")
    h = pd.DataFrame({"Open": o["Open"].first(), "High": o["High"].max(), "Low": o["Low"].min(),
                      "Close": o["Close"].last()}).dropna(subset=["Close"])
    return h[[dt.time(9, 30) <= t < dt.time(16, 0) for t in h.index.time]]

def _cloud(hl2, a, b):
    ea, eb = ema(hl2, a), ema(hl2, b)
    return ea, eb, pd.concat([ea, eb], axis=1).max(axis=1), pd.concat([ea, eb], axis=1).min(axis=1)

def context(t, m1, m5, d1, asof):
    m1 = m1[m1.index <= asof]
    if m1.empty or m1.index[-1].date() != asof.date():
        return None
    day = asof.date()
    today = m1[m1.index.date == day]
    tr = rth(today)
    dd = d1[d1.index.date < day] if len(d1) else d1
    if tr.empty or len(dd) < 60:
        return None
    c = dict(t=t, asof=asof, price=float(m1["Close"].iloc[-1]))
    # 10m clouds; state is judged on the latest closed bar
    b = to10(m1)
    hl2 = (b["High"] + b["Low"]) / 2
    for a_, b_ in ((5, 12), (8, 9), (34, 50)):
        ea, eb, top, bot = _cloud(hl2, a_, b_)
        c[f"e{a_}"], c[f"e{b_}"], c[f"top{a_}"], c[f"bot{a_}"] = ea, eb, top, bot
    closed = b.index + pd.Timedelta(minutes=10 + P["t_lag_min"]) <= asof
    if closed.sum() < 3:
        return None
    c["b10"], c["closed_n"] = b, int(closed.sum())
    i = c["closed_n"] - 1
    c["i"] = i
    c["C"], c["Cp"] = float(b["Close"].iloc[i]), float(b["Close"].iloc[i - 1])
    c["bar_end"] = b.index[i] + pd.Timedelta(minutes=10)
    v = lambda k, j=i: float(c[k].iloc[j])
    c["t512"], c["b512"], c["t3450"], c["b3450"] = v("top5"), v("bot5"), v("top34"), v("bot34")
    c["over512"], c["under512"] = c["C"] > c["t512"], c["C"] < c["b512"]
    c["over3450"], c["under3450"] = c["C"] > c["t3450"], c["C"] < c["b3450"]
    c["in3450"] = not (c["over3450"] or c["under3450"])
    # daily context
    atr = float(wilder_atr(dd, P["atr_len"]).iloc[-1])
    c.update(atr=atr, pdh=float(dd["High"].iloc[-1]), pdl=float(dd["Low"].iloc[-1]), pdc=float(dd["Close"].iloc[-1]),
             pdc2=float(dd["Close"].iloc[-2]))
    c["hod"], c["lod"], c["open"] = float(tr["High"].max()), float(tr["Low"].min()), float(tr["Open"].iloc[0])
    pm = premarket(today)
    c["pmh"] = float(pm["High"].max()) if len(pm) else np.nan
    c["pml"] = float(pm["Low"].min()) if len(pm) else np.nan
    c["gap"] = 100 * (c["open"] / c["pdc"] - 1)
    c["chg"] = 100 * (c["price"] / c["pdc"] - 1)
    c["dtr"] = 100 * (c["hod"] - c["lod"]) / atr
    c["inside_day"] = c["hod"] <= c["pdh"] and c["lod"] >= c["pdl"]
    c["rvol"] = pace_rvol(m1, d1, asof)
    # trigger T = close of the latest closed RTH 10m bar
    rb = rth(b.iloc[: i + 1])
    rb = rb[rb.index.date == day]
    c["T"] = float(rb["Close"].iloc[-1]) if len(rb) else c["open"]
    # daily clouds, today's partial bar included
    dl = dd[["Open", "High", "Low", "Close"]].copy()
    dl.loc[pd.Timestamp(day, tz=ET)] = [c["open"], c["hod"], c["lod"], c["price"]]
    dh = (dl["High"] + dl["Low"]) / 2
    c["daily"] = dl
    c["dvol"] = dd["Volume"] if "Volume" in dd else None
    for a_, b_ in ((5, 12), (20, 21), (50, 55)):
        ea, eb, top, bot = _cloud(dh, a_, b_)
        c[f"D{a_}"] = dict(fast=ea, slow=eb, top=top, bot=bot)
        ea, eb, top, bot = _cloud(dl["Close"], a_, b_)
        c[f"D{a_}c"] = dict(fast=ea, slow=eb, top=top, bot=bot)
    # 1H 34/50
    h = _hourly(m5, m1, asof)
    c["h1"] = None
    if len(h) > 60:
        hh = (h["High"] + h["Low"]) / 2
        ea, eb, top, bot = _cloud(hh, 34, 50)
        hc = h.index + pd.Timedelta(minutes=60) <= asof   # only closed hourly bars carry signals
        c["h1"] = dict(bars=h, fast=ea, slow=eb, top=top, bot=bot, closed=hc)
    return c

# ---------------------------------------------------------------- shared grade / cond

def grade(c, side):
    """INFERRED from ~120 rows across tabs (fits most, not all; NVDA B+ with BEAR COND 3/3 is unexplained):
    C = inside day; 'CHOP · IN 34/50' = closed bar inside the 10m 34/50; CHOP RANGE = still inside the premarket
    range on the trade side (long under PMH / short over PML); else BULL|BEAR COND n/3 counting
    [not inside day, past PMH|PML, past the 10m 34/50]. A+ needs 3/3. CHOP RANGE grades A when the 10m 5/12
    agrees with the side, else B+. A cond that points against the side is B+."""
    long = side == "LONG"
    if c["inside_day"]:
        return "C", "INSIDE DAY · CHOP"
    if c["in3450"]:
        return "B+", "CHOP · IN 34/50"
    lvl = c["pmh"] if long else c["pml"]
    past_lvl = (c["price"] >= lvl) if long else (c["price"] <= lvl)
    if lvl == lvl and not past_lvl:
        agree = c["over512"] if long else c["under512"]
        return ("A" if agree else "B+"), "CHOP RANGE"
    with_side = c["over3450"] if long else c["under3450"]
    n = 1 + int(lvl != lvl or past_lvl) + int(with_side)
    word = "BULL" if long else "BEAR"
    if not with_side:
        return "B+", "MIXED COND"
    return ("A+" if n == 3 else "A"), f"{word} COND {n}/3"

def setup_tag(c, side):
    d = (c["price"] - c["T"]) / c["atr"] * (1 if side == "LONG" else -1)
    return "OFFSIDE" if d < P["offside_atr"] else ("RAN" if d >= P["ran_atr"] else "FRESH")

def row(c, tab, side, status, **extra):
    g, cond = grade(c, side)
    r = dict(tab=tab, ticker=c["t"], theme=universe.theme_of(c["t"]), side=side, status=status, grade=g, cond=cond,
             price=round(c["price"], 2), chg_pct=round(c["chg"], 2), gap_pct=round(c["gap"], 2),
             pmh=round(c["pmh"], 2) if c["pmh"] == c["pmh"] else None, pml=round(c["pml"], 2) if c["pml"] == c["pml"] else None,
             trigger=round(c["T"], 2), setup=setup_tag(c, side), rvol=round(c["rvol"], 2) if c["rvol"] == c["rvol"] else None,
             dtr_pct=round(c["dtr"]), cloud_512=f'{c["b512"]:.2f}-{c["t512"]:.2f}', cloud_3450=f'{c["b3450"]:.2f}-{c["t3450"]:.2f}')
    r.update(extra)
    return r

# ---------------------------------------------------------------- 10m event helpers

def ev_512(c, j):
    """Events on closed 10m bar j: curl up / curl down (5 crosses 12), hold (bull cloud, wick into it, close over),
    reclaim / break down (close back over the cloud top / under the cloud bottom)."""
    e5, e12, top, bot, cl, lo, hi = c["e5"], c["e12"], c["top5"], c["bot5"], c["b10"]["Close"], c["b10"]["Low"], c["b10"]["High"]
    out = []
    if e5.iloc[j - 1] <= e12.iloc[j - 1] and e5.iloc[j] > e12.iloc[j]:
        out.append("Curl up")
    if e5.iloc[j - 1] >= e12.iloc[j - 1] and e5.iloc[j] < e12.iloc[j]:
        out.append("Curl down")
    if e5.iloc[j] > e12.iloc[j] and lo.iloc[j] <= top.iloc[j] and cl.iloc[j] > top.iloc[j] and cl.iloc[j - 1] > top.iloc[j - 1]:
        out.append("Hold")
    if cl.iloc[j - 1] <= top.iloc[j - 1] and cl.iloc[j] > top.iloc[j]:
        out.append("Reclaim")
    if cl.iloc[j - 1] >= bot.iloc[j - 1] and cl.iloc[j] < bot.iloc[j]:
        out.append("Break down")
    return out

def latest_512_event(c, kinds, lookback):
    day = c["asof"].date()
    for j in range(c["i"], max(c["i"] - lookback, 1), -1):
        ts = c["b10"].index[j]
        if ts.date() != day or not (dt.time(9, 30) <= ts.time() < dt.time(16, 0)):
            break
        hit = [k for k in ev_512(c, j) if k in kinds]
        if hit:
            return hit[0], j, ts + pd.Timedelta(minutes=10)
    return None

# ---------------------------------------------------------------- tabs

def tab_gap_go(c):
    out = []
    if T["gap_go_list_rvol"] and (c["rvol"] or 0) < T["gap_go_rvol"]:
        return out
    if c["gap"] >= T["gap_pct"]:
        ok = [c["price"] > c["pmh"] if c["pmh"] == c["pmh"] else True, not c["under512"], (c["rvol"] or 0) >= T["gap_go_rvol"]]
        why = [w for w, k in zip(["under PMH", "under 10m 5/12", "low pace RVol"], ok) if not k]
        out.append(row(c, "gap_go", "LONG", "GO" if all(ok) else "WAIT", reason=" · ".join(why)))
    if c["gap"] <= -T["gap_pct"]:
        ok = [c["price"] < c["pml"] if c["pml"] == c["pml"] else True, not c["over512"], (c["rvol"] or 0) >= T["gap_go_rvol"]]
        why = [w for w, k in zip(["over PML", "over 10m 5/12", "low pace RVol"], ok) if not k]
        out.append(row(c, "gap_go", "SHORT", "GO" if all(ok) else "WAIT", reason=" · ".join(why)))
    return out

def tab_gap_crap(c):
    if c["gap"] >= T["gap_pct"] and c["under512"]:
        st = "GO" if c["under3450"] else "WAIT"
        return [row(c, "gap_crap", "SHORT", st, reason="" if st == "GO" else "over 10m 34/50")]
    return []

def tab_gap_crap_v1(c):
    if c["gap"] <= -T["gap_pct"] and c["over512"]:
        return [row(c, "gap_crap_v1", "LONG", "GO" if c["over3450"] else "WAIT")]
    if c["gap"] >= T["gap_pct"] and c["under512"]:
        return [row(c, "gap_crap_v1", "SHORT", "GO" if c["under3450"] else "WAIT")]
    return []

def tab_gap_down_fade(c):
    if c["gap"] <= -T["gap_pct"] and c["under512"]:
        why = [w for w, k in [("over 10m 34/50", c["under3450"]), (f'ATR {c["dtr"]:.0f}% used', c["dtr"] < T["atr_wait_pct"])] if not k]
        return [row(c, "gap_down_fade", "SHORT", "WAIT" if why else "GO", reason=" · ".join(why))]
    return []

def tab_curls(c):
    """Latest 10m 5/12 curl/hold today. Golden Rule: longs only over the 10m 34/50, shorts only under it."""
    e = latest_512_event(c, ("Curl up", "Curl down", "Hold"), T["curl_lookback_bars"])
    if not e:
        return []
    kind, j, end = e
    side = "SHORT" if kind == "Curl down" else "LONG"
    ok = c["over3450"] if side == "LONG" else c["under3450"]
    r = row(c, "curls_512", side, "GO" if ok else "WAIT", event=f"{kind} 10m 5/12", event_bar=end.strftime("%H:%M"))
    r["_listed"] = kind in T["curl_kinds"] and c["i"] - j < T["curl_fresh_bars"] and ok
    return [r]

def _fresh(c, kind):
    e = latest_512_event(c, (kind,), T["fresh_bars"])
    return e

def tab_fail(c):
    e = _fresh(c, "Break down")
    if e and c["under512"]:
        return [row(c, "fail_512", "SHORT", "GO" if c["under3450"] else "WAIT", event_bar=e[2].strftime("%H:%M"))]
    return []

def tab_fade(c):
    e = _fresh(c, "Curl down")
    if e:
        return [row(c, "fade_512", "SHORT", "GO" if c["under3450"] else "WAIT", event_bar=e[2].strftime("%H:%M"))]
    return []

def tab_holds(c):
    """C18 5/12 Pullback Hold + Reclaim (long, over 34/50): a closed bar in the last few dipped into the 5/12
    and the latest closed bar is back over it; stop = runner = 5/12 cloud bottom (INFERRED from PLTR/SYM/SOUN).
    C19 Hold + Reject is the short mirror under the 34/50. C2 5/12 Reclaim over 10m 34/50: stop = 34/50 top,
    runner = 5/12 bottom (INFERRED from RBRK/UUUU/VICR). C5 34/50 Bounce & Hold: stop = 34/50 bottom,
    runner = 34/50 top (INFERRED from ROBO)."""
    b, i = c["b10"], c["i"]
    lo, hi, cl = b["Low"], b["High"], b["Close"]
    k = range(max(i - T["fresh_bars"] + 1, 1), i + 1)
    r2 = lambda x: round(float(x), 2)
    out = []
    if c["over512"] and c["over3450"]:
        if any(cl.iloc[j - 1] <= c["top5"].iloc[j - 1] and cl.iloc[j] > c["top5"].iloc[j] for j in k):
            out.append(row(c, "holds_512", "LONG", "GO", setup_code="C2", setup_name="5/12 Reclaim over 10m 34/50",
                           stop=r2(c["t3450"]), runner=r2(c["b512"])))
        elif c["e5"].iloc[i] > c["e12"].iloc[i] and any(lo.iloc[j] <= c["top5"].iloc[j] for j in k):
            out.append(row(c, "holds_512", "LONG", "GO", setup_code="C18", setup_name="5/12 Pullback Hold + Reclaim",
                           stop=r2(c["b512"]), runner=r2(c["b512"])))
        elif any(lo.iloc[j] <= c["top34"].iloc[j] for j in k):
            out.append(row(c, "holds_512", "LONG", "GO", setup_code="C5", setup_name="34/50 Bounce & Hold",
                           stop=r2(c["b3450"]), runner=r2(c["t3450"])))
    if c["under512"] and c["under3450"] and c["e5"].iloc[i] < c["e12"].iloc[i] and any(hi.iloc[j] >= c["bot5"].iloc[j] for j in k):
        out.append(row(c, "holds_512", "SHORT", "GO", setup_code="C19", setup_name="5/12 Hold + Reject",
                       stop=r2(c["t512"]), runner=r2(c["t512"])))
    return out

def tab_reclaim_3450(c):
    b, i = c["b10"]["Close"], c["i"]
    k = range(max(i - T["reclaim_fresh_bars"] + 1, 1), i + 1)
    L = T["reclaim_from_bars"]
    came_from = lambda j, under: any((b.iloc[x] < c["bot34"].iloc[x]) if under else (b.iloc[x] > c["top34"].iloc[x])
                                     for x in range(max(j - L, 0), j)) if L else True
    if c["over3450"] and any(b.iloc[j - 1] <= c["top34"].iloc[j - 1] and b.iloc[j] > c["top34"].iloc[j] and came_from(j, True) for j in k):
        return [row(c, "reclaim_3450", "LONG", "GO")]
    if c["under3450"] and any(b.iloc[j - 1] >= c["bot34"].iloc[j - 1] and b.iloc[j] < c["bot34"].iloc[j] and came_from(j, False) for j in k):
        return [row(c, "reclaim_3450", "SHORT", "GO")]
    return []

def _state(px, top, bot):
    return "G" if px > top else ("R" if px < bot else "A")

def six_cloud(c):
    """INFERRED order: 10m 5/12, 10m 34/50, 1H 34/50, D 5/12, D 20/21, D 50/55 (G over, R under, A inside).
    The stream never labels the squares; compare.py measures how well this order fits."""
    px = c["price"]
    s = [_state(px, c["t512"], c["b512"]), _state(px, c["t3450"], c["b3450"])]
    h = c["h1"]
    s.append(_state(px, float(h["top"].iloc[-1]), float(h["bot"].iloc[-1])) if h else "A")
    for k in ("D5", "D20", "D50"):
        s.append(_state(px, float(c[k]["top"].iloc[-1]), float(c[k]["bot"].iloc[-1])))
    return "".join(s)

def mtf_triggers(c):
    """Daily triggers compare today's partial bar with yesterday; 1H triggers use the latest closed hourly bar.
    RECLAIM: back over the cloud top after closing under it. HOLD: wick into the cloud, still over it.
    CURL: fast EMA crosses the slow (direction from the cross). REJECT: wick into the cloud from under, still under.
    BOUNCE (1H): low tags the cloud and the bar closes over it after the prior bar also closed over it."""
    out = []
    px = c["price"]
    dl = c["daily"]
    lo_t, hi_t, pc = float(dl["Low"].iloc[-1]), float(dl["High"].iloc[-1]), float(dl["Close"].iloc[-2])
    N = T["mtf_reclaim_days"]
    cls = dl["Close"]
    for name, k in (("D 5/12", "D5"), ("D 20/21", "D20"), ("D 50/55", "D50")):
        d = c[k + ("c" if T["mtf_src"] == "close" else "")]
        top, bot, ptop, pbot = (float(d["top"].iloc[-1]), float(d["bot"].iloc[-1]), float(d["top"].iloc[-2]), float(d["bot"].iloc[-2]))
        fa = d["fast"]
        f, s, fp, sp = float(fa.iloc[-1]), float(d["slow"].iloc[-1]), float(fa.iloc[-2]), float(d["slow"].iloc[-2])
        if T["mtf_curl"] == "slope":
            up = fa.iloc[-1] > fa.iloc[-2] and fa.iloc[-2] <= fa.iloc[-3]
            dn = fa.iloc[-1] < fa.iloc[-2] and fa.iloc[-2] >= fa.iloc[-3]
        else:
            up, dn = fp <= sp and f > s, fp >= sp and f < s
        if up:
            out.append((name + " CURL", "LONG"))
        elif dn:
            out.append((name + " CURL", "SHORT"))
        # RECLAIM: a daily close crossed over the cloud top within the last N sessions (today counts) and price is still over
        crossed = any(cls.iloc[-j - 1] <= d["top"].iloc[-j - 1] and cls.iloc[-j] > d["top"].iloc[-j] for j in range(1, N + 1))
        lost = any(cls.iloc[-j - 1] >= d["bot"].iloc[-j - 1] and cls.iloc[-j] < d["bot"].iloc[-j] for j in range(1, N + 1))
        if px > top and crossed:
            out.append((name + " RECLAIM", "LONG"))
        elif px > top and lo_t <= top * (1 + T["mtf_touch"]):
            out.append((name + " HOLD", "LONG"))
        elif px < bot and lost:
            out.append((name + " LOST", "SHORT"))
        elif px < bot and hi_t >= bot * (1 - T["mtf_touch"]):
            out.append((name + " REJECT", "SHORT"))
    h = c["h1"]
    if h:
        hb, cl = h["bars"], h["closed"]
        idx = np.where(cl)[0]
        if len(idx) >= 2:
            j, jp = idx[-1], idx[-2]
            C, Cp, L, H = hb["Close"].iloc[j], hb["Close"].iloc[jp], hb["Low"].iloc[j], hb["High"].iloc[j]
            top, bot, ptop = h["top"].iloc[j], h["bot"].iloc[j], h["top"].iloc[jp]
            f, s, fp, sp = h["fast"].iloc[j], h["slow"].iloc[j], h["fast"].iloc[jp], h["slow"].iloc[jp]
            fa = h["fast"]
            if T["mtf_curl"] == "slope" and j >= 2:
                up1, dn1 = fa.iloc[j] > fa.iloc[jp] and fa.iloc[jp] <= fa.iloc[idx[-3]], fa.iloc[j] < fa.iloc[jp] and fa.iloc[jp] >= fa.iloc[idx[-3]]
            else:
                up1, dn1 = fp <= sp and f > s, fp >= sp and f < s
            if up1:
                out.append(("1H 34/50 CURL", "LONG"))
            elif dn1:
                out.append(("1H 34/50 CURL", "SHORT"))
            if Cp <= ptop and C > top:
                out.append(("1H 34/50 RECLAIM", "LONG"))
            elif L <= top and C > top and Cp > ptop:
                out.append(("1H 34/50 BOUNCE", "LONG"))
            elif C > top and hb["Low"].iloc[idx[-3:]].min() <= top:
                out.append(("1H 34/50 HOLD", "LONG"))
            elif H >= bot and C < bot:
                out.append(("1H 34/50 REJECT", "SHORT"))
    if T["curl10"] == "slope":
        # 10m 5 EMA turned within the last few closed bars and is still pointing that way
        f5, i = c["e5"], c["i"]
        for j in range(i, max(i - T["curl10_bars"], 2), -1):
            if f5.iloc[j] > f5.iloc[j - 1] and f5.iloc[j - 1] <= f5.iloc[j - 2] and f5.iloc[i] >= f5.iloc[i - 1]:
                out.append(("5/12 CURL", "LONG")); break
            if f5.iloc[j] < f5.iloc[j - 1] and f5.iloc[j - 1] >= f5.iloc[j - 2] and f5.iloc[i] <= f5.iloc[i - 1]:
                out.append(("5/12 CURL", "SHORT")); break
    else:
        e = latest_512_event(c, ("Curl up", "Curl down"), T["fresh_bars"])
        if e:
            out.append(("5/12 CURL", "LONG" if e[0] == "Curl up" else "SHORT"))
    return out

def tab_mtf_setups(c):
    trig = mtf_triggers(c)
    if not trig:
        return []
    longs = [n for n, s in trig if s == "LONG"]
    shorts = [n for n, s in trig if s == "SHORT"]
    htf_l = [n for n in longs if not n.startswith("5/12")]
    htf_s = [n for n in shorts if not n.startswith("5/12")]
    if not htf_l and not htf_s:
        return []
    side = "LONG" if len(htf_l) >= len(htf_s) else "SHORT"
    tags = longs if side == "LONG" else shorts
    ok = (not c["under3450"]) if side == "LONG" else (not c["over3450"])
    return [row(c, "mtf_setups", side, "GO" if ok else "WAIT", htf_triggers=", ".join(tags[:3]), six_cloud=six_cloud(c))]

def tab_cloud_highs(c, m1, m5, d1):
    r = cloud_highs.evaluate(c["t"], m1, m5, d1, c["asof"])
    if not r:
        return []
    r = dict(r)
    r.update(tab="cloud_highs", side="LONG")
    return [r]

def _today10(c):
    b = c["b10"].iloc[: c["i"] + 1]
    return b[(b.index.date == c["asof"].date()) & np.array([dt.time(9, 30) <= t < dt.time(16, 0) for t in b.index.time])]

def tab_ten_am(c):
    """10 AM Rule lesson (ripstereducation.com/trade-recaps/10-am-trading-concept/). Window 10:00-10:30 ET, 10m chart,
    5/12 and 34/50. Shown all day once a setup has printed in the window, like the other tabs.
    - 10 AM flag breakout (long): large open spike, then 2-3 closed 10m bars hold over the 5/12, ideally over PMH.
      Risk: flag low or the 5/12.
    - 10 AM bear flag breakdown (short): under PML, rejecting the 5/12 or the 34/50. Stop PMH / last bar high / 12 EMA.
    - 10 AM rejection short (B-, B+ if the 34/50 is lost): broke PMH, topped 10:00-10:20, big upper wick, then a 5/12 break.
    - B- curl reversal (long): counter-trend under the 34/50, holds a level with higher lows and closes over the 5/12.
      Target the 34/50."""
    if c["asof"].time() < dt.time(10, 10):
        return []
    tb = _today10(c)
    if len(tb) < 4:
        return []
    win = tb[[dt.time(10, 0) <= t < dt.time(10, 30) for t in tb.index.time]]
    pre = tb[[t < dt.time(10, 0) for t in tb.index.time]]
    if win.empty or pre.empty:
        return []
    ix = [tb.index.get_loc(t) for t in win.index]
    pos = lambda t: c["b10"].index.get_loc(t)
    e5, top5, bot5, top34, bot34 = c["e5"], c["top5"], c["bot5"], c["top34"], c["bot34"]
    out, r2 = [], lambda x: round(float(x), 2)
    orh, orl = float(pre["High"].max()), float(pre["Low"].min())
    spike = (orh - c["open"]) / c["atr"]
    # flag breakout: open spike, then the window bars hold over the 5/12 (2-3 closes)
    holds = [t for t in win.index if win.loc[t, "Close"] > top5.iloc[pos(t)]]
    if spike >= T["ten_am_spike_atr"] and len(holds) >= 2 and c["over512"]:
        st = "GO" if (c["pmh"] != c["pmh"] or c["price"] > c["pmh"]) and not c["under3450"] else "WAIT"
        out.append(row(c, "ten_am", "LONG", st, setup_name="10 AM flag breakout", stop=r2(min(win["Low"].min(), c["b512"])),
                       or_high=r2(orh), or_low=r2(orl)))
    # bear flag breakdown: under PML in the window, bar highs reject the 5/12 or 34/50
    rej = [t for t in win.index if win.loc[t, "High"] >= bot5.iloc[pos(t)] and win.loc[t, "Close"] < bot5.iloc[pos(t)]]
    if c["pml"] == c["pml"] and win["Close"].iloc[-1] < c["pml"] and rej and c["under512"]:
        out.append(row(c, "ten_am", "SHORT", "GO" if not c["over3450"] else "WAIT", setup_name="10 AM bear flag breakdown",
                       stop=r2(min(c["pmh"], float(c["e12"].iloc[c["i"]]))), or_high=r2(orh), or_low=r2(orl)))
    # rejection short: broke PMH, day high printed 10:00-10:20, closes back under the 5/12
    if c["pmh"] == c["pmh"] and c["hod"] > c["pmh"]:
        hod_t = tb["High"].idxmax()
        if dt.time(10, 0) <= hod_t.time() <= dt.time(10, 20) and c["under512"]:
            g = "B+" if c["under3450"] else "B-"
            out.append(row(c, "ten_am", "SHORT", "GO", setup_name=f"10 AM rejection short ({g})", stop=r2(c["hod"]),
                           or_high=r2(orh), or_low=r2(orl)))
    # B- curl reversal: under the 34/50 at the open, 10m 5 crosses over 12 in the window and closes over the 5/12
    cur = [t for t in win.index if e5.iloc[pos(t) - 1] <= c["e12"].iloc[pos(t) - 1] and e5.iloc[pos(t)] > c["e12"].iloc[pos(t)]]
    if cur and pre["Close"].iloc[-1] < bot34.iloc[pos(pre.index[-1])] and c["over512"]:
        lows = win["Low"].values
        hl = len(lows) < 2 or lows[-1] >= lows[:-1].min()
        out.append(row(c, "ten_am", "LONG", "GO" if hl else "WAIT", setup_name="B- curl reversal",
                       stop=r2(win["Low"].min()), target=r2(c["b3450"]), or_high=r2(orh), or_low=r2(orl)))
    return out

def tab_mtf_magnets(c):
    if c["in3450"]:
        return []
    side = "LONG" if c["over3450"] else "SHORT"
    px, tg = c["price"], []
    clouds = [("D", c["D20"]), ("D", c["D50"])]
    if c["h1"]:
        clouds.append(("1H", c["h1"]))
    for name, d in clouds:
        top, bot = float(d["top"].iloc[-1]), float(d["bot"].iloc[-1])
        if side == "LONG" and bot > px:
            tg.append((bot - px, name, bot))
        if side == "SHORT" and top < px:
            tg.append((px - top, name, top))
    if not tg:
        return []
    dist, name, lvl = min(tg)
    ok = c["over512"] if side == "LONG" else c["under512"]
    return [row(c, "mtf_magnets", side, "GO" if ok else "WAIT", next_cloud=name, next_level=round(lvl, 2),
                next_atr=round(dist / c["atr"], 2))]

def tab_atr_movers(c):
    """ATR and RVol lesson: a stock that has moved its full ATR or more is extended and needs a catalyst to keep going;
    a high-RVol move still under its ATR has room."""
    m = (c["price"] - c["pdc"]) / c["atr"]
    if abs(m) >= T["atr_mover_mult"]:
        side = "LONG" if m > 0 else "SHORT"
        return [row(c, "atr_movers", side, "GO", atr_move=round(m, 2),
                    room="extended" if c["dtr"] >= 100 else "room left")]
    return []

def tab_day2(c):
    """Day 2 / Day 3 lesson (ripstereducation.com/ripster-clouds/day-2-day-3-setups/). A Day 1 is a session with a big
    range or big gap on RVol above ~1.5; the name stays on the list for days 2 and 3. Four setups:
    1 Day 1 up, Day 2 holds the clouds or pushes over yesterday's pivot -> continuation long
    2 Day 1 up, Day 2 under the pivots and clouds -> short
    3 Day 1 down, Day 2 over the clouds and pivots -> reversal long (risk: prior 10m low / cloud low / 1H support)
    4 Day 1 down, Day 2 rejecting the clouds -> continuation short
    'Close everything when the 5/12 breaks.' Big range/gap: GUESS of >= 1.5 ATR range, >= 5% move or >= 4% gap."""
    dd = c["daily"].iloc[:-1]
    vol = c.get("dvol")
    out = []
    for back in range(1, T["day2_max_day"]):
        if len(dd) < back + 21:
            break
        d1r = dd.iloc[-back]; prev = dd.iloc[-back - 1]
        rng = (d1r["High"] - d1r["Low"]) / c["atr"]
        mv = 100 * (d1r["Close"] / prev["Close"] - 1)
        gp = 100 * (d1r["Open"] / prev["Close"] - 1)
        rv = None
        if vol is not None and len(vol) > back + 20:
            rv = float(vol.iloc[-back] / vol.iloc[-back - 20:-back].mean())
        big = rng >= T["day2_atr_mult"] or abs(mv) >= T["day2_pct"] or abs(gp) >= 4.0
        if not big or (rv is not None and rv < T["day2_rvol"]):
            continue
        up = d1r["Close"] > d1r["Open"]
        pivot_h, pivot_l = c["pdh"], c["pdl"]
        if up and (c["over512"] and not c["under3450"] or c["price"] > pivot_h):
            setup, side = "1 Day 2 continuation long", "LONG"
        elif up and c["under512"] and c["under3450"] and c["price"] < c["pdc"]:
            setup, side = "2 Day 2 short (lost pivots + clouds)", "SHORT"
        elif not up and c["over512"] and c["over3450"] and c["price"] > c["pdc"]:
            setup, side = "3 Day 2 reversal long", "LONG"
        elif not up and c["under512"] and not c["over3450"]:
            setup, side = "4 Day 2 continuation short", "SHORT"
        else:
            continue
        out.append(row(c, "day2", side, "GO", setup_name=setup, day_n=back + 1, day1=str(dd.index[-back].date()),
                       day1_chg=round(mv, 2), day1_range_atr=round(rng, 2), day1_rvol=round(rv, 2) if rv else None,
                       stop=round(c["b512"] if side == "LONG" else c["t512"], 2)))
        break
    return out

def tab_after_hours(c, m1):
    if c["asof"].time() < dt.time(16, 5):
        return []
    tod = m1[(m1.index.date == c["asof"].date()) & (m1.index <= c["asof"])]
    rc = rth(tod)
    post = tod[tod.index.time >= dt.time(16, 0)]
    if rc.empty or post.empty:
        return []
    close, last = float(rc["Close"].iloc[-1]), float(post["Close"].iloc[-1])
    m = 100 * (last / close - 1)
    if abs(m) >= T["ah_pct"]:
        side = "LONG" if m > 0 else "SHORT"
        ok = c["over512"] if side == "LONG" else c["under512"]
        return [row(c, "after_hours", side, "GO" if ok else "WAIT", ah_chg=round(m, 2), rth_close=round(close, 2))]
    return []

def tab_runner_flow(c):
    """4 Rules lesson, rule 4: 'hold while 10-minute candles ride the 5-12; exit when a 10-minute candle closes against it.'
    RIDING = over the 10m 34/50 and every closed bar of the current run closed over the 5/12 bottom (GO);
    RUNNER EXIT = the latest closed bar closed under the 5/12 after a run of >= runner_min_bars (WAIT). Shorts mirror.
    The desk pairs this with options flow; this replica has no options feed, so flow columns are empty."""
    tb = _today10(c)
    if len(tb) < T["runner_min_bars"] + 1:
        return []
    pos = [c["b10"].index.get_loc(t) for t in tb.index]
    cl = tb["Close"].values
    bot = np.array([c["bot5"].iloc[p] for p in pos]); top = np.array([c["top5"].iloc[p] for p in pos])
    out = []
    for side, ok, through in (("LONG", cl > bot, cl < bot), ("SHORT", cl < top, cl > top)):
        if side == "LONG" and not c["over3450"] and not through[-1]:
            continue
        if side == "SHORT" and not c["under3450"] and not through[-1]:
            continue
        run = 0
        for k in range(len(cl) - (2 if through[-1] else 1), -1, -1):
            if ok[k]:
                run += 1
            else:
                break
        if run < T["runner_min_bars"]:
            continue
        if through[-1]:
            out.append(row(c, "runner_flow", side, "WAIT", event="RUNNER EXIT 10m 5/12 break", run_bars=run, flow=None))
        else:
            out.append(row(c, "runner_flow", side, "GO", event="RIDING 10m 5/12", run_bars=run,
                           stop=round(c["b512"] if side == "LONG" else c["t512"], 2), flow=None))
    return out

def tab_gap_down_reversal(c):
    """Repeatable Setups lesson: 'gap down reversal' = a gap down that reclaims the prior close. Golden Rule applies."""
    if c["gap"] <= -T["gap_pct"] and c["price"] > c["pdc"]:
        return [row(c, "gap_down_reversal", "LONG", "GO" if c["over3450"] and c["over512"] else "WAIT")]
    return []

def tab_prev_day_levels(c):
    """Repeatable Setups lesson H-K: previous-day-high breakout longs, previous-day-low shorts; 10m clouds must agree."""
    out = []
    if c["price"] > c["pdh"]:
        out.append(row(c, "prev_day_levels", "LONG", "GO" if c["over3450"] and c["over512"] else "WAIT", level="PDH",
                           level_px=round(c["pdh"], 2)))
    if c["price"] < c["pdl"]:
        out.append(row(c, "prev_day_levels", "SHORT", "GO" if c["under3450"] and c["under512"] else "WAIT", level="PDL",
                       level_px=round(c["pdl"], 2)))
    return out

def tab_session_setups(c):
    """Repeatable Setups lesson, session table: midday curls and bear flag breakdowns (11:30-2:00), power hour curl or
    squeeze (3:00-4:00). A 10m 5/12 curl in the session window, Golden Rule on the 10m 34/50."""
    t = c["bar_end"].time()
    if dt.time(11, 30) < t <= dt.time(14, 0):
        sess = "midday"
    elif dt.time(15, 0) < t <= dt.time(16, 0):
        sess = "power hour"
    else:
        return []
    e = latest_512_event(c, ("Curl up", "Curl down", "Break down"), T["fresh_bars"])
    if not e:
        return []
    kind, j, end = e
    lo, hi = (dt.time(11, 30), dt.time(14, 0)) if sess == "midday" else (dt.time(15, 0), dt.time(16, 0))
    if not (lo < end.time() <= hi):
        return []
    if kind == "Curl up" and c["over3450"]:
        return [row(c, "session_setups", "LONG", "GO", setup_name=f"{sess} curl", event_bar=end.strftime("%H:%M"))]
    if kind in ("Curl down", "Break down") and c["under3450"] and sess == "midday":
        return [row(c, "session_setups", "SHORT", "GO", setup_name="midday bear flag breakdown", event_bar=end.strftime("%H:%M"))]
    return []

TABS = ["gap_go", "gap_crap", "gap_crap_v1", "gap_down_fade", "curls_512", "fail_512", "fade_512", "holds_512",
        "reclaim_3450", "mtf_setups", "cloud_highs", "ten_am", "mtf_magnets", "atr_movers", "day2", "after_hours",
        "runner_flow", "gap_down_reversal", "prev_day_levels", "session_setups"]

def run_all(m1s, m5s, d1s, asof, tickers=None, only=None):
    want = set(only or TABS)
    rows = {k: [] for k in TABS + ["top_plays"]}
    names = tickers or [t for t in m1s if t not in EXCLUDE]
    for t in names:
        if t not in m1s:
            continue
        m1, m5, d1 = m1s[t], m5s.get(t, pd.DataFrame()), d1s.get(t, pd.DataFrame())
        try:
            c = context(t, m1, m5, d1, asof)
            if c is None:
                continue
            for k, f in (("gap_go", tab_gap_go), ("gap_crap", tab_gap_crap), ("gap_crap_v1", tab_gap_crap_v1),
                         ("gap_down_fade", tab_gap_down_fade), ("curls_512", tab_curls), ("fail_512", tab_fail),
                         ("fade_512", tab_fade), ("holds_512", tab_holds), ("reclaim_3450", tab_reclaim_3450),
                         ("mtf_setups", tab_mtf_setups), ("ten_am", tab_ten_am), ("mtf_magnets", tab_mtf_magnets),
                         ("atr_movers", tab_atr_movers), ("day2", tab_day2), ("runner_flow", tab_runner_flow),
                         ("gap_down_reversal", tab_gap_down_reversal), ("prev_day_levels", tab_prev_day_levels),
                         ("session_setups", tab_session_setups)):
                if k in want:
                    rows[k] += f(c)
            if "cloud_highs" in want:
                rows["cloud_highs"] += tab_cloud_highs(c, m1, m5, d1)
            if "after_hours" in want:
                rows["after_hours"] += tab_after_hours(c, m1)
        except Exception as ex:
            print(f"[{t}] {type(ex).__name__}: {ex}", file=sys.stderr)
    out = {k: pd.DataFrame(v) for k, v in rows.items()}
    cu = out["curls_512"]
    if len(cu):
        out["flow_curls"] = cu.drop(columns="_listed")
        out["curls_512"] = cu[cu["_listed"]].drop(columns="_listed").reset_index(drop=True)
    else:
        out["flow_curls"] = cu
    # Top Plays (GUESS): A+ GO names in two or more of the scans on the same side
    hits = {}
    for k in ("gap_go", "gap_down_fade", "gap_crap", "holds_512", "reclaim_3450", "mtf_setups", "cloud_highs", "curls_512"):
        df = out[k]
        if len(df):
            for r in df[(df.status == "GO") & (df.grade == "A+") & (df.rvol.fillna(0) >= T["top_min_rvol"])].itertuples():
                hits.setdefault((r.ticker, r.side), []).append(k)
    out["top_plays"] = pd.DataFrame([dict(tab="top_plays", ticker=t, side=s, status="GO", grade="A+", scans=", ".join(v))
                                     for (t, s), v in hits.items() if len(v) >= T["top_min_scans"]])
    return out

def regime(m1s, asof):
    """CONFIRMED by the banner text: CHOP when SPY and QQQ are both inside their premarket high/low range."""
    st = {}
    for t in ("SPY", "QQQ"):
        if t not in m1s:
            return "UNKNOWN", {}
        x = m1s[t][(m1s[t].index.date == asof.date()) & (m1s[t].index <= asof)]
        pm = premarket(x)
        if pm.empty or x.empty:
            return "UNKNOWN", {}
        px, h, l = float(x["Close"].iloc[-1]), float(pm["High"].max()), float(pm["Low"].min())
        st[t] = dict(price=round(px, 2), pmh=round(h, 2), pml=round(l, 2), where="inside" if l <= px <= h else ("above" if px > h else "below"))
    w = {v["where"] for v in st.values()}
    name = "CHOP" if w == {"inside"} else ("TREND UP" if w == {"above"} else ("TREND DOWN" if w == {"below"} else "MIXED"))
    return name, st

def write(out, folder, asof, reg):
    os.makedirs(folder, exist_ok=True)
    lines = [f"# RipCloudScanner, latest scan {asof:%Y-%m-%d %H:%M} ET", "",
             f"Regime: **{reg[0]}** " + " · ".join(f'{k} {v["price"]} {v["where"]} premarket range {v["pml"]}-{v["pmh"]}' for k, v in reg[1].items()),
             "", "Chop day targets about 50% ATR, trend day about 100% ATR (desk banner).", "",
             "| Tab | Long GO | Long WAIT | Short GO | Short WAIT |", "|---|---|---|---|---|"]
    for k in TABS + ["top_plays"]:
        df = out[k]
        tv.add_column(df).to_csv(f"{folder}/{k}.csv", index=False)
        if len(df):
            cnt = lambda s, st: int(((df.side == s) & (df.status == st)).sum())
            lines.append(f"| {k} | {cnt('LONG','GO')} | {cnt('LONG','WAIT')} | {cnt('SHORT','GO')} | {cnt('SHORT','WAIT')} |")
        else:
            lines.append(f"| {k} | 0 | 0 | 0 | 0 |")
    for k in TABS + ["top_plays"]:
        df = out[k]
        if len(df) == 0:
            continue
        lines += ["", f"## {k}", f"_{TAB_SPECS.get(k, '')}_", ""]
        cols = [x for x in ["status", "side", "ticker", "price", "chg_pct", "gap_pct", "grade", "cond", "setup", "trigger", "rvol",
                            "dtr_pct", "event", "event_bar", "setup_code", "stop", "runner", "htf_triggers", "six_cloud",
                            "next_cloud", "next_level", "or_state", "setup_name", "target", "day_n", "day1_chg", "day1_rvol",
                            "run_bars", "level", "room", "atr_move", "prior_day_chg", "ah_chg", "scans", "reason"] if x in df.columns]
        top = df.sort_values(["status"]).head(25)
        lines.append("| " + " | ".join(cols) + " |")
        lines.append("|" + "---|" * len(cols))
        ti = cols.index("ticker") if "ticker" in cols else -1
        for r in top[cols].itertuples(index=False):
            cells = ["" if (isinstance(v, float) and v != v) or v is None else str(v) for v in r]
            if ti >= 0 and cells[ti]:
                cells[ti] = tv.md_ticker(cells[ti])
            lines.append("| " + " | ".join(cells) + " |")
    open(f"{folder}/LATEST.md", "w").write("\n".join(lines) + "\n")

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--data", required=True, help="folder with m1/m5/d1 parquet (the data branch)")
    ap.add_argument("--asof", help='ET time, e.g. "2026-12-02 15:30"; default now')
    ap.add_argument("--out", default="tabs_out")
    a = ap.parse_args()
    import data
    m1, m5, d1 = data.load_parquet(a.data)
    asof = pd.Timestamp(a.asof, tz=ET) if a.asof else pd.Timestamp.now(tz=ET).floor("min")
    out = run_all(m1, m5, d1, asof)
    write(out, a.out, asof, regime(m1, asof))
    print(open(f"{a.out}/LATEST.md").read()[:3000])

if __name__ == "__main__":
    main()
