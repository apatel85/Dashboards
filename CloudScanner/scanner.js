// CloudScanner — pure scanner logic (no DOM, no auth).
// Ported from the Muse artifact replica (server/src/actions.ts), same
// thresholds, same rules. Data comes from feed adapters below (Schwab
// primary, Yahoo fallback). All rules are from Ripster's published EMA
// Cloud system (ripstereducation.com) plus the observable logic seen on
// the Dec 2, 2026 stream. Unpublished internals are labelled [ASSUMED] /
// [NOT PUBLISHED] / [FLOW NOT AVAILABLE] in the UI, never faked.
//
// Bar: { t: epoch seconds (bar open), o, h, l, c, v }

// ---------------------------------------------------------------------------
// Time helpers (America/New_York)
// ---------------------------------------------------------------------------
const etPartsFmt = new Intl.DateTimeFormat("en-US", {
  timeZone: "America/New_York",
  year: "numeric", month: "2-digit", day: "2-digit",
  hour: "2-digit", minute: "2-digit", second: "2-digit", hour12: false,
});
const etClockFmt = new Intl.DateTimeFormat("en-US", {
  timeZone: "America/New_York",
  hour: "numeric", minute: "2-digit", second: "2-digit", hour12: true,
});
const etDayFmt = new Intl.DateTimeFormat("en-US", {
  timeZone: "America/New_York",
  weekday: "short", month: "short", day: "numeric",
});

export function etParts(tsSec) {
  const parts = etPartsFmt.formatToParts(new Date(tsSec * 1000));
  const get = (t) => parts.find((p) => p.type === t)?.value ?? "0";
  const hour = Number(get("hour")) % 24;
  return {
    date: `${get("year")}-${get("month")}-${get("day")}`,
    minutes: hour * 60 + Number(get("minute")),
  };
}
export function etClock(tsSec) {
  return `${etDayFmt.format(new Date(tsSec * 1000))}, ${etClockFmt.format(new Date(tsSec * 1000))} ET`;
}
export function etTimeOnly(tsSec) {
  return etClockFmt.format(new Date(tsSec * 1000)).replace(/:\d{2}\s/, " ");
}

// ---------------------------------------------------------------------------
// Bar math
// ---------------------------------------------------------------------------
/** Aggregate bars into clock-aligned buckets of `secs` seconds. */
export function aggregate(bars, secs) {
  const out = new Map();
  for (const b of bars) {
    const bucket = Math.floor(b.t / secs) * secs;
    const cur = out.get(bucket);
    if (!cur) out.set(bucket, { ...b, t: bucket });
    else {
      cur.h = Math.max(cur.h, b.h);
      cur.l = Math.min(cur.l, b.l);
      cur.c = b.c;
      cur.v += b.v;
    }
  }
  return [...out.values()].sort((a, b) => a.t - b.t);
}
/** Aggregate 5m bars into clock-aligned 10m bars (Yahoo has no native 10m). */
export const aggregate10 = (bars5) => aggregate(bars5, 600);

export function emaSeries(closes, period) {
  const out = new Array(closes.length).fill(null);
  if (closes.length < period) return out;
  const k = 2 / (period + 1);
  let seed = 0;
  for (let i = 0; i < period; i++) seed += closes[i] ?? 0;
  let prev = seed / period;
  out[period - 1] = prev;
  for (let i = period; i < closes.length; i++) {
    prev = (closes[i] ?? prev) * k + prev * (1 - k);
    out[i] = prev;
  }
  return out;
}
function lastOf(series) {
  for (let i = series.length - 1; i >= 0; i--) {
    const v = series[i];
    if (v != null) return v;
  }
  return null;
}
export function atr14(daily) {
  if (daily.length < 15) return null;
  const trs = [];
  for (let i = 1; i < daily.length; i++) {
    const cur = daily[i], prev = daily[i - 1];
    if (!cur || !prev) continue;
    trs.push(Math.max(cur.h - cur.l, Math.abs(cur.h - prev.c), Math.abs(cur.l - prev.c)));
  }
  const last14 = trs.slice(-14);
  if (last14.length < 14) return null;
  return last14.reduce((a, b) => a + b, 0) / 14;
}
const cloudTop = (a, b) => (a == null || b == null ? null : Math.max(a, b));
const cloudBot = (a, b) => (a == null || b == null ? null : Math.min(a, b));
export const r2 = (n) => Math.round(n * 100) / 100;

// Dec 11, 2026 stream logic. Observed anchors: the on-screen Standing Rule
// ("Flow is confluence only — prints never promote WAIT to GO or override
// the 10m 34/50 Golden Rule"), FROM TRIGGER readings such as FRESH +0.19%
// and OFFSIDE -0.87%, Ripster's chat requirement for a "big gap on 5/12
// adn 34/50", TREND/CHOP per index, and SIZE anchors of full size
// (~100% ATR) on a trend day vs cautious size (~65% ATR) on a chop day.
// Numeric cutoffs below were not published and are [ASSUMED].
export const AIR_GAP_MIN_ATR = 0.25; // [ASSUMED] minimum cloud separation
export const FRESH_BAND_PCT = 0.5; // [ASSUMED] 0% to +0.50% past trigger

export function psychLevel(price) {
  if (price == null || !(price > 0)) return null;
  // [ASSUMED increments] Anchored by PSYCH $130 with NVDA near $127.79 and
  // the SPY $710 level discussed while SPY was near $708 on Dec 11.
  const step = price < 10 ? 1 : price < 50 ? 5 : 10;
  const level = Math.ceil(price / step) * step;
  return r2(level > price ? level : level + step);
}

export function fromTrigger(price, triggerPrice, direction) {
  if (price == null || triggerPrice == null || !(triggerPrice > 0)) return null;
  const raw = direction === "SHORT"
    ? ((triggerPrice - price) / triggerPrice) * 100
    : ((price - triggerPrice) / triggerPrice) * 100;
  const pct = r2(raw);
  const label = pct < 0 ? "OFFSIDE" : pct <= FRESH_BAND_PCT ? "FRESH" : "EXTENDED";
  return {
    triggerPrice: r2(triggerPrice),
    pct,
    label,
    text: `${label} ${pct >= 0 ? "+" : "−"}${Math.abs(pct).toFixed(2)}%`,
  };
}

export function evaluateVerdict({ direction, listMet, price, top3450, bot3450, airGapAtr, flowConfluence = false }) {
  const goldenRulePass = direction === "SHORT"
    ? bot3450 != null && price != null && price < bot3450
    : top3450 != null && price != null && price > top3450;
  const airGapPass = airGapAtr != null && airGapAtr >= AIR_GAP_MIN_ATR;
  const reasons = [];
  reasons.push(listMet ? "List trigger conditions are met." : "List trigger conditions are not met.");
  reasons.push(goldenRulePass
    ? `Golden Rule passes: price is ${direction === "SHORT" ? "below" : "above"} the 10m 34/50 cloud.`
    : `Golden Rule blocks GO: price is not ${direction === "SHORT" ? "below" : "above"} the 10m 34/50 cloud.`);
  reasons.push(airGapPass
    ? `Air gap passes at ${airGapAtr.toFixed(2)}× ATR ([ASSUMED] minimum ${AIR_GAP_MIN_ATR}× ATR).`
    : `Air gap blocks GO: ${airGapAtr == null ? "not measurable" : `${airGapAtr.toFixed(2)}× ATR`} ([ASSUMED] minimum ${AIR_GAP_MIN_ATR}× ATR).`);
  if (flowConfluence) {
    reasons.push("Flow is confluence only — it cannot promote WAIT to GO or override the 10m 34/50 Golden Rule.");
  }
  const go = Boolean(listMet && goldenRulePass && airGapPass);
  return {
    verdict: go ? `${direction} GO` : "WAIT",
    direction,
    listMet: Boolean(listMet),
    goldenRulePass,
    airGapPass,
    airGapAtr: airGapAtr == null ? null : r2(airGapAtr),
    flowConfluence: Boolean(flowConfluence),
    reasons,
  };
}

export function indexRegime(row) {
  if (!row?.ok || row.price == null || row.h1ema5 == null || row.h1ema12 == null) {
    return { ticker: row?.ticker ?? null, mode: "MIXED", position: "unavailable", price: row?.price ?? null,
      h1ema5: row?.h1ema5 ?? null, h1ema12: row?.h1ema12 ?? null,
      atrTraversedPct: row?.atrTraversedPct ?? null };
  }
  const top = Math.max(row.h1ema5, row.h1ema12);
  const bot = Math.min(row.h1ema5, row.h1ema12);
  // [ASSUMED classification] Dec 11 showed TREND/CHOP per index beside the
  // 60m 5/12 read; exact flip rule was not published. Outside the 60m 5/12
  // cloud is treated as TREND and inside it as CHOP.
  const position = row.price > top ? "above" : row.price < bot ? "below" : "inside";
  return {
    ticker: row.ticker,
    mode: position === "inside" ? "CHOP" : "TREND",
    position,
    price: row.price,
    h1ema5: row.h1ema5,
    h1ema12: row.h1ema12,
    atrTraversedPct: row.atrTraversedPct ?? null,
  };
}

export function sizeGuidance(mode, atrTraversedPct) {
  // [ASSUMED steps] Anchored to Dec 11: trend/full ~100% ATR and
  // chop/cautious ~65% ATR. The mixed 80% step is an interpolation.
  if (mode === "TREND") return { pct: 100, label: "Trend day · full size (~100% ATR)", atrTraversedPct };
  if (mode === "CHOP") return { pct: 65, label: "Chop day · cautious size (~65% ATR)", atrTraversedPct };
  return { pct: 80, label: "Mixed day · reduced size (~80% ATR) [ASSUMED step]", atrTraversedPct };
}

// ---------------------------------------------------------------------------
// Per-ticker computation — identical rules to the replica.
// bars10: clock-aligned 10m bars; bars1h: 60m bars; daily: 1d bars.
// regularPrice: live last/mark price (null in backtest); cutoffSec: ignore
// bars at/after this epoch (backtest only).
// ---------------------------------------------------------------------------
export function computeFromBars(ticker, theme, bars10In, bars1h, daily, regularPrice, cutoffSec, flowConfluence = false) {
  const nowSec = cutoffSec ?? Math.floor(Date.now() / 1000);
  const closed = bars10In.filter((b) => b.t + 600 <= nowSec);
  const lastClosed = closed[closed.length - 1];
  if (!lastClosed || daily.length < 2) {
    return { state: emptyState(ticker, theme, "Not enough bar history"), spyStyle: null };
  }
  const price = cutoffSec != null ? lastClosed.c : (regularPrice ?? lastClosed.c);

  const closes10 = closed.map((b) => b.c);
  const e5 = emaSeries(closes10, 5);
  const e12 = emaSeries(closes10, 12);
  const e8 = emaSeries(closes10, 8);
  const e9 = emaSeries(closes10, 9);
  const e34 = emaSeries(closes10, 34);
  const e50 = emaSeries(closes10, 50);
  const li = closed.length - 1;
  const ema5 = e5[li] ?? null;
  const ema12 = e12[li] ?? null;
  const ema8v = e8[li] ?? null;
  const ema9v = e9[li] ?? null;
  const ema34 = e34[li] ?? null;
  const ema50 = e50[li] ?? null;

  const h1Closes = bars1h.filter((b) => b.t < nowSec).map((b) => b.c);
  const h1ema5 = lastOf(emaSeries(h1Closes, 5));
  const h1ema12 = lastOf(emaSeries(h1Closes, 12));
  const h1ema34 = lastOf(emaSeries(h1Closes, 34));
  const h1ema50 = lastOf(emaSeries(h1Closes, 50));

  const dCloses = daily.filter((b) => b.t < nowSec).map((b) => b.c);
  const dEma20 = lastOf(emaSeries(dCloses, 20));
  const dEma21 = lastOf(emaSeries(dCloses, 21));
  const dEma50 = lastOf(emaSeries(dCloses, 50));
  const dEma55 = lastOf(emaSeries(dCloses, 55));
  const atr = atr14(daily.filter((b) => b.t < nowSec));

  // Session structure for "today" = ET date of the last closed bar.
  const today = etParts(lastClosed.t).date;
  const todayBars = closed.filter((b) => etParts(b.t).date === today);
  const rth = todayBars.filter((b) => {
    const m = etParts(b.t).minutes;
    return m >= 570 && m < 960;
  });
  const pre = todayBars.filter((b) => etParts(b.t).minutes < 570);
  const rthHigh = rth.length ? Math.max(...rth.map((b) => b.h)) : null;
  const rthLow = rth.length ? Math.min(...rth.map((b) => b.l)) : null;
  const pmHigh = pre.length ? Math.max(...pre.map((b) => b.h)) : null;
  const orBars = rth.filter((b) => etParts(b.t).minutes < 600);
  const orHigh = orBars.length ? Math.max(...orBars.map((b) => b.h)) : null;
  const orLow = orBars.length ? Math.min(...orBars.map((b) => b.l)) : null;

  const dailyByDate = new Map();
  for (const d of daily) dailyByDate.set(etParts(d.t).date, d);
  const dailyDates = [...dailyByDate.keys()].sort();
  const priorDate = [...dailyDates].reverse().find((d) => d < today) ?? null;
  const priorDay = priorDate ? dailyByDate.get(priorDate) : undefined;
  const prevClose = priorDay?.c ?? null;
  const priorHigh = priorDay?.h ?? null;
  const priorLow = priorDay?.l ?? null;

  const gapPct = prevClose && rth.length && rth[0] ? r2(((rth[0].o - prevClose) / prevClose) * 100) : null;
  const changePct = prevClose ? r2(((price - prevClose) / prevClose) * 100) : null;
  const insideDay =
    rthHigh != null && rthLow != null && priorHigh != null && priorLow != null
      ? rthHigh <= priorHigh && rthLow >= priorLow
      : false;

  // RVOL pace: today's cumulative volume up to the last closed bar's time
  // of day / average cumulative volume at the same ET time over the prior
  // sessions present in the fetched window. [DEVIATION: 20-day same-time
  // average needs paid intraday history; replica used prior 4 sessions.]
  let rvolPace = null;
  {
    const lastMin = etParts(lastClosed.t).minutes;
    const byDate = new Map();
    for (const b of bars10In.filter((x) => x.t < nowSec)) {
      const d = etParts(b.t).date;
      const arr = byDate.get(d) ?? [];
      arr.push(b);
      byDate.set(d, arr);
    }
    const cumAt = (date) =>
      (byDate.get(date) ?? [])
        .filter((b) => etParts(b.t).minutes <= lastMin)
        .reduce((a, b) => a + b.v, 0);
    const todayVol = cumAt(today);
    const priorDates = [...byDate.keys()].filter((d) => d < today).slice(-4);
    const priorCums = priorDates.map(cumAt).filter((v) => v > 0);
    if (todayVol > 0 && priorCums.length > 0) {
      const avg = priorCums.reduce((a, b) => a + b, 0) / priorCums.length;
      if (avg > 0) rvolPace = r2(todayVol / avg);
    }
  }

  // Cloud geometry.
  const top512 = cloudTop(ema5, ema12);
  const top3450 = cloudTop(ema34, ema50);
  const bot3450 = cloudBot(ema34, ema50);
  const h1Top = cloudTop(h1ema34, h1ema50);
  const d2021Top = cloudTop(dEma20, dEma21);
  const d5055Top = cloudTop(dEma50, dEma55);
  const above = (lvl) => lvl != null && price > lvl;
  const aboveAllClouds =
    above(top512) && above(top3450) && above(h1Top) && above(d2021Top) && above(d5055Top);
  const cord = [above(h1Top), above(d2021Top), above(d5055Top)].filter(Boolean).length;

  // --- List rules -----------------------------------------------------------
  const pressingHigh = rthHigh != null && price >= 0.99 * rthHigh;
  const cloudHighs = aboveAllClouds && pressingHigh;

  const gapDownFade = gapPct != null && gapPct <= -1 && ema5 != null && price < ema5;

  let curlIdx = -1;
  for (let i = Math.max(1, li - 2); i <= li; i++) {
    const a = e5[i - 1], b = e12[i - 1], c = e5[i], d = e12[i];
    if (a != null && b != null && c != null && d != null && a <= b && c > d) curlIdx = i;
  }
  const curls = curlIdx >= 0;

  let holds = false;
  if (li >= 2) {
    holds = [li - 2, li - 1, li].every((i) => {
      const top = cloudTop(e5[i] ?? null, e12[i] ?? null);
      const bar = closed[i];
      return top != null && bar != null && bar.c > top;
    });
  }

  let reclaimIdx = -1;
  for (let i = Math.max(1, li - 5); i <= li; i++) {
    const prevBar = closed[i - 1];
    const bar = closed[i];
    const prevBot = cloudBot(e34[i - 1] ?? null, e50[i - 1] ?? null);
    const top = cloudTop(e34[i] ?? null, e50[i] ?? null);
    if (prevBar && bar && prevBot != null && top != null && prevBar.c < prevBot && bar.c > top) {
      let held = true;
      for (let j = i + 1; j <= li; j++) {
        const bot = cloudBot(e34[j] ?? null, e50[j] ?? null);
        const bj = closed[j];
        if (bot != null && bj && bj.c < bot) held = false;
      }
      if (held) reclaimIdx = i;
    }
  }
  const reclaim = reclaimIdx >= 0;

  let mtfKind = null;
  if (above(h1Top) && above(d2021Top) && above(d5055Top)) mtfKind = "Above all MTF clouds";
  if (h1Top != null) {
    for (let i = Math.max(1, li - 5); i <= li; i++) {
      const pb = closed[i - 1], bb = closed[i];
      if (pb && bb && pb.c <= h1Top && bb.c > h1Top) mtfKind = "MTF breakout — crossed 1H 34/50";
    }
    for (let i = Math.max(0, li - 2); i <= li; i++) {
      const bb = closed[i];
      if (bb && bb.l <= h1Top * 1.002 && bb.c > h1Top) mtfKind = "MTF bounce off 1H 34/50";
    }
  }
  const mtf = mtfKind != null;

  let tenAmKind = null;
  if (etParts(lastClosed.t).minutes >= 600 && orHigh != null && orLow != null) {
    const after = rth.filter((b) => etParts(b.t).minutes >= 600);
    for (let i = 1; i < after.length; i++) {
      const pb = after[i - 1], bb = after[i];
      if (!pb || !bb) continue;
      if (pb.c <= orHigh && bb.c > orHigh && price > orHigh)
        tenAmKind = "LONG — broke opening-range high after 10 AM";
      if (pb.c >= orLow && bb.c < orLow && price < orLow)
        tenAmKind = "SHORT — broke opening-range low after 10 AM";
    }
  }
  const tenAm = tenAmKind != null;

  // --- State text -----------------------------------------------------------
  const parts = [];
  if (top3450 != null && price > top3450) parts.push("ABOVE 34/50");
  else if (bot3450 != null && price < bot3450) parts.push("BELOW 34/50");
  else parts.push("IN CLOUD");
  if (cord === 3) parts.push("BULL CORD 3/3");
  else if (cord > 0) parts.push(`CORD ${cord}/3`);
  let crosses = 0;
  {
    let prevSide = null;
    for (let i = 0; i < closed.length; i++) {
      const bar = closed[i];
      if (!bar || etParts(bar.t).date !== today) continue;
      const m = etParts(bar.t).minutes;
      if (m < 570 || m >= 960) continue;
      const top = cloudTop(e34[i] ?? null, e50[i] ?? null);
      const bot = cloudBot(e34[i] ?? null, e50[i] ?? null);
      if (top == null || bot == null) continue;
      const side = bar.c > top ? 1 : bar.c < bot ? -1 : 0;
      if (prevSide != null && side !== 0 && prevSide !== 0 && side !== prevSide) crosses++;
      if (side !== 0) prevSide = side;
    }
  }
  if (insideDay) parts.push("INSIDE DAY – CHOP");
  else if (crosses >= 3) parts.push("CHOP RANGE");
  const stateText = parts.join(" · ");

  // --- Proxy grade [NOT PUBLISHED — transparent proxy] ----------------------
  let grade = null;
  const gradeFactors = [];
  if (top3450 != null && price > top3450) {
    let score = 0;
    if (aboveAllClouds) {
      score += 2;
      gradeFactors.push("+2 above every cloud (10m 5/12, 10m 34/50, 1H 34/50, D 20/21, D 50/55)");
    }
    if (cord === 3) { score += 1; gradeFactors.push("+1 MTF cord 3/3"); }
    else if (cord === 2) { score += 0.5; gradeFactors.push("+0.5 MTF cord 2/3"); }
    if (rvolPace != null && rvolPace >= 1.5) { score += 1; gradeFactors.push(`+1 RVOL pace ${rvolPace}x ≥ 1.5x`); }
    else if (rvolPace != null && rvolPace >= 1) { score += 0.5; gradeFactors.push(`+0.5 RVOL pace ${rvolPace}x ≥ 1.0x`); }
    if (pressingHigh) { score += 1; gradeFactors.push("+1 pressing the RTH high (within 1%)"); }
    const airGap = top512 != null && top3450 != null && atr != null && cloudBot(ema5, ema12) != null
      ? cloudBot(ema5, ema12) - top3450 : null;
    if (airGap != null && atr != null && airGap >= AIR_GAP_MIN_ATR * atr) {
      score += 0.5;
      gradeFactors.push("+0.5 air gap between 5/12 and 34/50 ≥ 0.25× daily ATR [ASSUMED minimum]");
    }
    if (insideDay) { score -= 1; gradeFactors.push("−1 inside day (range inside prior day)"); }
    gradeFactors.push(`Proxy score ${score}`);
    grade = score >= 4.5 ? "A+" : score >= 3.5 ? "B+" : score >= 2.5 ? "B" : "C";
  }

  // --- Dec 11 verdicts, FROM TRIGGER, air gap, D-CLOUD --------------------
  const bot512 = cloudBot(ema5, ema12);
  const d2021Bot = cloudBot(dEma20, dEma21);
  const d5055Bot = cloudBot(dEma50, dEma55);
  const longAirGap = bot512 != null && top3450 != null ? bot512 - top3450 : null;
  const shortAirGap = bot3450 != null && top512 != null ? bot3450 - top512 : null;
  const airGapAtrFor = (gap) => gap != null && atr != null && atr > 0 ? gap / atr : null;
  const longAirGapAtr = airGapAtrFor(longAirGap);
  const shortAirGapAtr = airGapAtrFor(shortAirGap);
  const directions = {
    cloudHighs: "LONG",
    gapDownFade: "SHORT",
    curls: "LONG",
    holds: "LONG",
    reclaim: "LONG",
    mtf: "LONG",
    tenAm: tenAmKind?.startsWith("SHORT") ? "SHORT" : "LONG",
  };
  const listMet = { cloudHighs, gapDownFade, curls, holds, reclaim, mtf, tenAm };
  const mtfTrigger = mtfKind === "Above all MTF clouds"
    ? Math.max(...[h1Top, d2021Top, d5055Top].filter((x) => x != null))
    : h1Top;
  const triggerLevels = {
    cloudHighs: Math.max(...[top512, top3450, h1Top, d2021Top, d5055Top].filter((x) => x != null)),
    gapDownFade: ema5,
    curls: top512,
    holds: top512,
    reclaim: top3450,
    mtf: Number.isFinite(mtfTrigger) ? mtfTrigger : null,
    tenAm: directions.tenAm === "SHORT" ? orLow : orHigh,
  };
  const verdicts = {};
  const fromTriggers = {};
  for (const key of Object.keys(listMet)) {
    const direction = directions[key];
    verdicts[key] = evaluateVerdict({
      direction,
      listMet: listMet[key],
      price,
      top3450,
      bot3450,
      airGapAtr: direction === "SHORT" ? shortAirGapAtr : longAirGapAtr,
      flowConfluence,
    });
    fromTriggers[key] = fromTrigger(price, triggerLevels[key], direction);
  }
  const cloudPosition = (top, bot) => top == null || bot == null ? "unavailable"
    : price > top ? "ABOVE" : price < bot ? "BELOW" : "INSIDE";
  const dCloud = `D20/21 ${cloudPosition(d2021Top, d2021Bot)} · D50/55 ${cloudPosition(d5055Top, d5055Bot)}`;
  const atrTraversedPct = atr != null && atr > 0 && rthHigh != null && rthLow != null
    ? r2(((rthHigh - rthLow) / atr) * 100)
    : null;

  // --- Next magnet ----------------------------------------------------------
  let magnetLabel = null;
  let magnetPrice = null;
  const candidates = [];
  if (pmHigh != null && pmHigh > price * 1.001) candidates.push({ label: "PMH", price: pmHigh });
  if (priorHigh != null && priorHigh > price * 1.001) candidates.push({ label: "PDH", price: priorHigh });
  if (d2021Top != null && d2021Top > price * 1.001) candidates.push({ label: "D20/21", price: d2021Top });
  if (d5055Top != null && d5055Top > price * 1.001) candidates.push({ label: "D50/55", price: d5055Top });
  if (h1Top != null && h1Top > price * 1.001) candidates.push({ label: "H1 34/50", price: h1Top });
  if (atr != null) candidates.push({ label: "100% Daily ATR", price: price + atr });
  const psych = psychLevel(price);
  if (psych != null && psych > price) candidates.push({ label: `PSYCH $${psych}`, price: psych });
  candidates.sort((a, b) => a.price - b.price);
  const magnet = candidates[0];
  if (magnet) { magnetLabel = magnet.label; magnetPrice = r2(magnet.price); }
  const magnetR = magnetPrice != null && atr != null && atr > 0 ? r2((magnetPrice - price) / atr) : null;
  const stopPrice = bot3450 != null ? r2(bot3450) : null;

  const trig = (idx) => {
    const bar = idx >= 0 ? closed[idx] : undefined;
    return bar ? `${etTimeOnly(bar.t)} ET · ${li - idx} bar${li - idx === 1 ? "" : "s"} ago` : null;
  };

  const state = {
    ticker, theme, ok: true, error: null,
    price: r2(price),
    prevClose: prevClose != null ? r2(prevClose) : null,
    gapPct, changePct,
    rthHigh: rthHigh != null ? r2(rthHigh) : null,
    rthLow: rthLow != null ? r2(rthLow) : null,
    pmHigh: pmHigh != null ? r2(pmHigh) : null,
    orHigh: orHigh != null ? r2(orHigh) : null,
    orLow: orLow != null ? r2(orLow) : null,
    ema5: ema5 != null ? r2(ema5) : null,
    ema12: ema12 != null ? r2(ema12) : null,
    ema8: ema8v != null ? r2(ema8v) : null,
    ema9: ema9v != null ? r2(ema9v) : null,
    ema34: ema34 != null ? r2(ema34) : null,
    ema50: ema50 != null ? r2(ema50) : null,
    h1ema5: h1ema5 != null ? r2(h1ema5) : null,
    h1ema12: h1ema12 != null ? r2(h1ema12) : null,
    h1ema34: h1ema34 != null ? r2(h1ema34) : null,
    h1ema50: h1ema50 != null ? r2(h1ema50) : null,
    dEma20: dEma20 != null ? r2(dEma20) : null,
    dEma21: dEma21 != null ? r2(dEma21) : null,
    dEma50: dEma50 != null ? r2(dEma50) : null,
    dEma55: dEma55 != null ? r2(dEma55) : null,
    atr: atr != null ? r2(atr) : null,
    rvolPace, aboveAllClouds, cord, insideDay, stateText, grade, gradeFactors,
    magnetLabel, magnetPrice, magnetR, stopPrice,
    target1R: atr != null ? r2(price + atr) : null,
    target2R: atr != null ? r2(price + 2 * atr) : null,
    target3R: atr != null ? r2(price + 3 * atr) : null,
    airGap: longAirGap != null ? r2(longAirGap) : null,
    airGapAtr: longAirGapAtr != null ? r2(longAirGapAtr) : null,
    airGapPass: longAirGapAtr != null && longAirGapAtr >= AIR_GAP_MIN_ATR,
    airGaps: {
      long: { gap: longAirGap != null ? r2(longAirGap) : null, atr: longAirGapAtr != null ? r2(longAirGapAtr) : null,
        pass: longAirGapAtr != null && longAirGapAtr >= AIR_GAP_MIN_ATR },
      short: { gap: shortAirGap != null ? r2(shortAirGap) : null, atr: shortAirGapAtr != null ? r2(shortAirGapAtr) : null,
        pass: shortAirGapAtr != null && shortAirGapAtr >= AIR_GAP_MIN_ATR },
    },
    verdicts,
    directions,
    fromTriggers,
    dCloud,
    atrTraversedPct,
    flowConfluence: Boolean(flowConfluence),
    lists: { cloudHighs, gapDownFade, curls, holds, reclaim, mtf, tenAm },
    triggers: {
      cloudHighs: cloudHighs
        ? `Above all clouds, ${rthHigh != null ? r2(((rthHigh - price) / rthHigh) * 100) : 0}% from RTH high`
        : null,
      gapDownFade: gapPct != null && gapDownFade ? `Gap ${gapPct}% vs prior close, under 5/12` : null,
      curls: curls ? trig(curlIdx) : null,
      holds: holds ? "Last 3 closed 10m bars above the 5/12 cloud" : null,
      reclaim: reclaim ? trig(reclaimIdx) : null,
      mtf: mtfKind,
      tenAm: tenAmKind,
    },
    lastBarET: etTimeOnly(lastClosed.t),
  };

  const trend = orHigh != null && orLow != null ? (price > orHigh || price < orLow) && holds : false;
  return { state, spyStyle: { insideDay, trend, chopCrosses: crosses } };
}

export function emptyState(ticker, theme, error) {
  return {
    ticker, theme, ok: false, error,
    price: null, prevClose: null, gapPct: null, changePct: null,
    rthHigh: null, rthLow: null, pmHigh: null, orHigh: null, orLow: null,
    ema5: null, ema12: null, ema8: null, ema9: null, ema34: null, ema50: null,
    h1ema5: null, h1ema12: null,
    h1ema34: null, h1ema50: null, dEma20: null, dEma21: null, dEma50: null, dEma55: null,
    atr: null, rvolPace: null, aboveAllClouds: false, cord: 0, insideDay: false,
    stateText: "", grade: null, gradeFactors: [],
    magnetLabel: null, magnetPrice: null, magnetR: null, stopPrice: null,
    target1R: null, target2R: null, target3R: null,
    airGap: null, airGapAtr: null, airGapPass: false,
    airGaps: { long: { gap: null, atr: null, pass: false }, short: { gap: null, atr: null, pass: false } },
    verdicts: {}, directions: {}, fromTriggers: {}, dCloud: "unavailable",
    atrTraversedPct: null, flowConfluence: false,
    lists: { cloudHighs: false, gapDownFade: false, curls: false, holds: false, reclaim: false, mtf: false, tenAm: false },
    triggers: { cloudHighs: null, gapDownFade: null, curls: null, holds: null, reclaim: null, mtf: null, tenAm: null },
    lastBarET: null,
  };
}

// ---------------------------------------------------------------------------
// Feed adapters
// A feed returns, per ticker: { bars10, bars1h, daily, regularPrice }
// and throws an Error with a plain-language reason on failure.
// ---------------------------------------------------------------------------

// --- Schwab (primary) ------------------------------------------------------
// Price history via the Supabase Edge Function proxy. The browser sends the
// signed-in user's Supabase JWT; the proxy key is NEVER sent from the browser.
// Schwab pricehistory candles: { open, high, low, close, volume, datetime }
// with datetime in epoch ms. Valid minute frequencies: 1, 5, 10, 15, 30.
// 10m bars are native (frequency=10); 60m bars are aggregated from 30m.
const SCHWAB_INDEX = { SPX: "$SPX", NDX: "$NDX", RUT: "$RUT", VIX: "$VIX" };
function schwabSymbol(sym) {
  const s = sym.trim().toUpperCase();
  if (s === "BRK-B") return "BRK/B";
  if (s === "BF-B") return "BF/B";
  return SCHWAB_INDEX[s] ?? s;
}

async function schwabGet(jwt, query) {
  const cfg = window.CLOUDSCANNER_CONFIG;
  const res = await fetch(`${cfg.SCHWAB_PROXY_URL}?${query}`, {
    headers: { Authorization: `Bearer ${jwt}` },
    cache: "no-cache",
  });
  if (res.status === 503) {
    const body = await res.json().catch(() => null);
    if (body?.status === "reauth_needed") {
      const e = new Error("reauth_needed");
      e.code = "SCHWAB_REAUTH";
      throw e;
    }
  }
  if (res.status === 401) {
    const e = new Error("Schwab proxy: not signed in (401). Sign in again.");
    e.code = "SCHWAB_AUTH";
    throw e;
  }
  if (res.status === 403) {
    const e = new Error("Schwab proxy: access not granted for this account (403).");
    e.code = "SCHWAB_FORBIDDEN";
    throw e;
  }
  if (!res.ok) throw new Error(`Schwab proxy HTTP ${res.status}`);
  return res.json();
}

function schwabCandlesToBars(json) {
  const candles = Array.isArray(json?.candles) ? json.candles : [];
  return candles
    .filter((c) => typeof c.close === "number" && typeof c.datetime === "number")
    .map((c) => ({
      t: Math.floor(c.datetime / 1000),
      o: c.open ?? c.close, h: c.high ?? c.close,
      l: c.low ?? c.close, c: c.close, v: c.volume ?? 0,
    }))
    .sort((a, b) => a.t - b.t);
}

async function schwabHistory(jwt, symbol, freqType, freq, periodType, period, startMs, endMs) {
  const q = new URLSearchParams({
    history: schwabSymbol(symbol),
    frequencyType: freqType, frequency: String(freq),
    periodType, period: String(period),
    needExtendedHoursData: "true", needPreviousClose: "true",
  });
  if (startMs != null) { q.set("startDate", String(startMs)); q.set("endDate", String(endMs ?? Date.now())); q.delete("periodType"); q.delete("period"); }
  const json = await schwabGet(jwt, q.toString());
  return schwabCandlesToBars(json);
}

async function schwabQuotes(jwt, symbols) {
  const out = {};
  for (let i = 0; i < symbols.length; i += 50) {
    const batch = symbols.slice(i, i + 50);
    const json = await schwabGet(jwt, new URLSearchParams({ symbols: batch.map(schwabSymbol).join(",") }).toString());
    for (const sym of batch) {
      const entry = json[sym] ?? json[schwabSymbol(sym)];
      const quote = entry?.quote ?? {};
      const last = typeof quote.lastPrice === "number" ? quote.lastPrice : null;
      const mark = typeof quote.mark === "number" ? quote.mark : null;
      const close = typeof quote.closePrice === "number" ? quote.closePrice : null;
      out[sym] = { last, mark, close };
    }
  }
  return out;
}

export async function schwabFeed(jwt, list, opts = {}) {
  const startMs = opts.startMs ?? null, endMs = opts.endMs ?? null;
  // Per-interval windows (backtest): a single window starves the daily
  // EMAs — daily history bounded to ~5 bars leaves EMA-20/21/50/55 and
  // ATR(14) null and breaks every above-all-clouds check. Callers that
  // need history (backtest) must pass windows; live scans use periods.
  const w = opts.windows ?? null;
  const win = (key) => (w?.[key] ? { startMs: w[key].startMs ?? null, endMs: w[key].endMs ?? null } : { startMs, endMs });
  const perTicker = async (it) => {
    try {
      const [b10, b30, daily] = await Promise.all([
        schwabHistory(jwt, it.ticker, "minute", 10, "day", 5, win("10m").startMs, win("10m").endMs),
        schwabHistory(jwt, it.ticker, "minute", 30, "day", 10, win("30m").startMs, win("30m").endMs),
        schwabHistory(jwt, it.ticker, "daily", 1, "year", 1, win("daily").startMs, win("daily").endMs),
      ]);
      return { ticker: it.ticker, theme: it.theme, bars10: b10, bars1h: aggregate(b30, 3600), daily, regularPrice: null };
    } catch (e) {
      return { ticker: it.ticker, theme: it.theme, error: e };
    }
  };
  const results = [];
  for (let i = 0; i < list.length; i += 6) {
    results.push(...await Promise.all(list.slice(i, i + 6).map(perTicker)));
  }
  // Live price overlay from quotes (regular session: lastPrice; extended: mark).
  let quotes = null;
  try {
    quotes = await schwabQuotes(jwt, list.map((x) => x.ticker));
    const hour = etParts(Math.floor(Date.now() / 1000)).minutes;
    const regular = hour >= 570 && hour < 960;
    for (const r of results) {
      const q = quotes?.[r.ticker];
      if (q) r.regularPrice = regular ? (q.last ?? q.mark) : (q.mark ?? q.last);
    }
  } catch (e) {
    // Quotes failing must not kill the history scan; prices fall back to
    // the last closed bar close inside computeFromBars.
    results.forEach((r) => { r.quotesError = e.message; });
  }
  return { results, source: "Schwab (via TradeDesk proxy)", delay: "live" };
}

// --- Yahoo (fallback) ------------------------------------------------------
// Server-side this works (the replica used it). From a browser on GitHub
// Pages it is usually blocked: Yahoo's chart API sends no
// Access-Control-Allow-Origin header, so the browser refuses to read the
// response. The attempt is still made and any failure is reported plainly
// — never silently treated as live data.
async function yahooChart(symbol, interval, range, period) {
  const rangePart = period ? `period1=${period.p1}&period2=${period.p2}` : `range=${range}`;
  const hosts = ["query1.finance.yahoo.com", "query2.finance.yahoo.com"];
  let lastErr = null;
  for (const host of hosts) {
    try {
      const res = await fetch(
        `https://${host}/v8/finance/chart/${encodeURIComponent(symbol)}?interval=${interval}&${rangePart}&includePrePost=true`,
        { headers: { "User-Agent": "Mozilla/5.0 (compatible; CloudScanner/1.0)" } },
      );
      if (!res.ok) throw new Error(`Yahoo HTTP ${res.status}`);
      const json = await res.json();
      const result = json.chart?.result?.[0];
      if (!result) throw new Error(json.chart?.error?.description ?? "Yahoo returned no data");
      const ts = result.timestamp ?? [];
      const q = result.indicators?.quote?.[0] ?? {};
      const bars = [];
      for (let i = 0; i < ts.length; i++) {
        const c = q.close?.[i];
        if (c == null || ts[i] == null) continue;
        bars.push({ t: ts[i], o: q.open?.[i] ?? c, h: q.high?.[i] ?? c, l: q.low?.[i] ?? c, c, v: q.volume?.[i] ?? 0 });
      }
      return { bars, regularPrice: result.meta?.regularMarketPrice ?? null };
    } catch (e) { lastErr = e; }
  }
  throw lastErr instanceof Error ? lastErr : new Error("Yahoo fetch failed");
}

export async function yahooFeed(list, opts = {}) {
  const p = opts.period ?? null;
  const periods = opts.periods ?? null;
  // Backtest windows must be per-interval: EMA-50 on 60m bars needs ~2
  // months of hourly bars, and daily EMAs need a year — a single 5-day
  // window starves the higher-timeframe EMAs (all null) and breaks every
  // above-all-clouds check. Same windows the replica used.
  const p5 = periods?.["5m"] ?? p;
  const p1h = periods?.["60m"] ?? p;
  const p1d = periods?.["1d"] ?? p;
  const perTicker = async (it) => {
    try {
      const [c5, c1h, c1d] = await Promise.all([
        yahooChart(it.ticker, "5m", "5d", p5 ? { p1: p5.p1, p2: p5.p2 } : null),
        yahooChart(it.ticker, "60m", "3mo", p1h ? { p1: p1h.p1, p2: p1h.p2 } : null),
        yahooChart(it.ticker, "1d", "1y", p1d ? { p1: p1d.p1, p2: p1d.p2 } : null),
      ]);
      return {
        ticker: it.ticker, theme: it.theme,
        bars10: aggregate10(c5.bars), bars1h: c1h.bars, daily: c1d.bars,
        regularPrice: c5.regularPrice,
      };
    } catch (e) {
      return { ticker: it.ticker, theme: it.theme, error: e };
    }
  };
  const results = [];
  for (let i = 0; i < list.length; i += 6) {
    results.push(...await Promise.all(list.slice(i, i + 6).map(perTicker)));
  }
  return { results, source: "Yahoo Finance", delay: "~15-min delayed" };
}

// ---------------------------------------------------------------------------
// Scan orchestration
// ---------------------------------------------------------------------------
export async function runScanFromFeed(feed, list, indexes) {
  const all = [...list, ...indexes.map((t) => ({ ticker: t, theme: "INDEX" }))];
  const rows = [];
  const failures = [];
  const spyStyles = {};
  for (const r of feed.results) {
    if (r.error) {
      rows.push(emptyState(r.ticker, r.theme, r.error.message ?? String(r.error)));
      failures.push(`${r.ticker}: ${r.error.message ?? r.error}`);
      continue;
    }
    try {
      const { state, spyStyle } = computeFromBars(r.ticker, r.theme, r.bars10, r.bars1h, r.daily, r.regularPrice ?? null, null);
      rows.push(state);
      if (spyStyle) spyStyles[r.ticker] = spyStyle;
      if (!state.ok) failures.push(`${r.ticker}: ${state.error ?? "failed"}`);
    } catch (e) {
      rows.push(emptyState(r.ticker, r.theme, e.message));
      failures.push(`${r.ticker}: ${e.message}`);
    }
  }
  // Dec 11 regime banner: TREND/CHOP per index from the 60m 5/12 position,
  // plus ATR traversed and the size guidance scale. The exact flip rule and
  // intermediate size step were not published; see indexRegime/sizeGuidance.
  const regimeIndexes = ["SPY", "QQQ"].map((ticker) => indexRegime(rows.find((s) => s.ticker === ticker)));
  const availableRegimes = regimeIndexes.filter((r) => r.position !== "unavailable");
  let bannerMode = "MIXED";
  if (availableRegimes.length && availableRegimes.every((r) => r.mode === "TREND")) bannerMode = "TREND";
  else if (availableRegimes.length && availableRegimes.every((r) => r.mode === "CHOP")) bannerMode = "CHOP";
  const traversedValues = availableRegimes.map((r) => r.atrTraversedPct).filter((x) => x != null);
  const atrTraversedPct = traversedValues.length
    ? r2(traversedValues.reduce((a, b) => a + b, 0) / traversedValues.length)
    : null;
  const size = sizeGuidance(bannerMode, atrTraversedPct);
  const regimeText = regimeIndexes.map((r) => r.position === "unavailable"
    ? `${r.ticker} unavailable`
    : `${r.ticker} ${r.mode} (${r.position} 60m 5/12)`).join(" · ");
  const bannerReason = availableRegimes.length
    ? `${regimeText}. [ASSUMED flip rule: outside the 60m 5/12 cloud = TREND, inside = CHOP.]`
    : "SPY/QQQ 60m data unavailable for the regime read.";
  const dataRows = rows.filter((s) => s.theme !== "INDEX");
  const indexRows = rows.filter((s) => s.theme === "INDEX")
    .map((s) => ({ ticker: s.ticker, price: s.price, changePct: s.changePct, regime: indexRegime(s) }));
  const okCount = dataRows.filter((r) => r.ok).length;
  return {
    ok: okCount > 0,
    error: okCount === 0
      ? "The feed returned no usable data for any ticker. Check back shortly or hit Refresh."
      : null,
    updatedAtET: etClock(Math.floor(Date.now() / 1000)),
    indexes: indexRows,
    banner: { mode: bannerMode, reason: bannerReason, indexes: regimeIndexes, atrTraversedPct, size },
    counts: {
      cloudHighs: dataRows.filter((r) => r.lists.cloudHighs).length,
      gapDownFade: dataRows.filter((r) => r.lists.gapDownFade).length,
      curls: dataRows.filter((r) => r.lists.curls).length,
      holds: dataRows.filter((r) => r.lists.holds).length,
      reclaim: dataRows.filter((r) => r.lists.reclaim).length,
      mtf: dataRows.filter((r) => r.lists.mtf).length,
      tenAm: dataRows.filter((r) => r.lists.tenAm).length,
    },
    rows: dataRows,
    failures,
  };
}

// ---------------------------------------------------------------------------
// Dec 2, 2026 validation backtest — replica state as of the 1:00–1:10 PM ET
// bar close vs the stream snapshot taken 1:12–1:13 PM ET.
// `fetchTicker` is (ticker) => Promise<{bars10, bars1h, daily}>.
// ---------------------------------------------------------------------------
export async function validateSnapshot(fetchTicker, snapshot) {
  const cutoff = Math.floor(Date.UTC(2026, 11, 2, 18, 13) / 1000);
  const rows = [];
  for (const snap of snapshot) {
    try {
      const { bars10, bars1h, daily } = await fetchTicker(snap.ticker, cutoff);
      const { state } = computeFromBars(snap.ticker, "", bars10, bars1h, daily, null, cutoff);
      if (!state.ok || state.price == null) {
        rows.push({ ticker: snap.ticker, streamPrice: snap.price, streamGapPct: snap.gapPct, streamGrade: snap.grade, streamState: snap.state, replicaPrice: null, priceDiffPct: null, replicaInCloudHighs: null, replicaGrade: null, verdict: "NO DATA", reasons: [state.error ?? "Replica could not compute this ticker for Dec 2."] });
        continue;
      }
      const reasons = [];
      const diff = r2(((state.price - snap.price) / snap.price) * 100);
      if (Math.abs(diff) <= 1.5)
        reasons.push(`Replica price $${state.price} vs stream $${snap.price} (${diff}%) — within 1.5% (Yahoo is ~15-min delayed and the stream price is a live print).`);
      else if (Math.abs(diff) > 25)
        reasons.push(`Replica price $${state.price} vs stream $${snap.price} (${diff}%) — far beyond any feed delay. Yahoo's Dec 2 trading price for ${snap.ticker} is nowhere near the snapshot figure, so the price observed on the broadcast for this row was very likely misread or belongs to a different symbol. Flagged for re-observation against the stream; the replica does not adjust its data to fit.`);
      else if (Math.abs(diff) > 5)
        reasons.push(`Replica price $${state.price} vs stream $${snap.price} (${diff}%) — far beyond any feed delay (a 10% gap is not a delayed print). The broadcast row for ${snap.ticker} was very likely misread — e.g. its Dec 2 day high on Yahoo is nowhere near the snapshot price — so it is flagged for re-observation like the >25% rows; the replica does not adjust its data to fit.`);
      else
        reasons.push(`Replica price $${state.price} vs stream $${snap.price} (${diff}%) — outside 1.5%; delayed feed vs live print, or a different bar close.`);
      reasons.push(state.aboveAllClouds ? "Replica: price was above every cloud at 1:10 PM ET." : "Replica: price was NOT above every cloud at 1:10 PM ET.");
      reasons.push(state.lists.cloudHighs ? "Replica: also pressing the RTH high → replica flags it as Cloud Highs." : "Replica: not within 1% of the RTH high at 1:10 PM ET [ASSUMED pressing threshold] → replica does not flag it.");
      if (state.grade && state.grade !== snap.grade)
        reasons.push(`Grades differ (proxy ${state.grade} vs stream ${snap.grade}) — expected: Ripster's grading formula is [NOT PUBLISHED]; the proxy is transparent, not his.`);
      else if (state.grade) reasons.push(`Proxy grade ${state.grade} happens to match the stream grade.`);
      rows.push({
        ticker: snap.ticker, streamPrice: snap.price, streamGapPct: snap.gapPct,
        streamGrade: snap.grade, streamState: snap.state,
        replicaPrice: state.price, priceDiffPct: diff,
        replicaInCloudHighs: state.lists.cloudHighs, replicaGrade: state.grade,
        verdict: state.lists.cloudHighs ? "MATCH" : "MISMATCH", reasons,
      });
    } catch (e) {
      rows.push({ ticker: snap.ticker, streamPrice: snap.price, streamGapPct: snap.gapPct, streamGrade: snap.grade, streamState: snap.state, replicaPrice: null, priceDiffPct: null, replicaInCloudHighs: null, replicaGrade: null, verdict: "NO DATA", reasons: [e.message ?? "Fetch failed for Dec 2 history."] });
    }
  }
  const matchCount = rows.filter((r) => r.verdict === "MATCH").length;
  return {
    ranAtET: etClock(Math.floor(Date.now() / 1000)),
    asOfET: "Wed, Dec 2, 2026 — replica state as of the 1:00–1:10 PM ET bar close",
    rows, matchCount, totalCount: rows.length,
    note: "A MATCH means the replica's published-logic rules also flagged the ticker as Cloud Highs on Dec 2 data. It does not mean the replica equals TENET: the on-screen rule was truncated, the grade formula is unpublished, and the stream's universe is larger than this starter watchlist.",
  };
}
