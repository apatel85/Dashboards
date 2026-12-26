#!/usr/bin/env node
/**
 * fetch-earnings.mjs — Nasdaq earnings calendar + Yahoo/SEC enrichment
 * → data/earnings.json (TradeDesk EarningsEntry[] contract).
 *
 * Keyless sources only (all verified live 2026-10-14):
 *  - Nasdaq unofficial calendar API: 14 single-date requests (loop; the API
 *    ignores range params). Fields: symbol, name, marketCap ("$…"), 
 *    epsForecast ("$4.45"), time (time-pre-market / time-after-hours).
 *    NOTE: no revenue-forecast field exists → rev_est_b is null (honest).
 *  - PAST 60 days (same Nasdaq calendar, looped backwards): rows carry
 *    the ACTUAL reported EPS in `eps` and the surprise % in `surprise`
 *    (verified: (eps - epsForecast) / epsForecast == surprise). 60 days,
 *    not 30: a 30-day window can never show a 30-trading-day move (only
 *    ~22 trading days elapse in 30 calendar days), so the window is 60
 *    days and the 30d figure populates for reports older than ~42 days.
 *    Past entries get status 'reported' plus post-earnings performance vs
 *    the close on the report date: perf_1d/7d/30d = closes 1/7/30 trading
 *    days after the report; perf_to_date = latest close. Null where the
 *    window hasn't elapsed yet. Past entries are lean (no options chain,
 *    no SEC health, no news — the point is the price reaction, and the
 *    full enrichment would triple the runtime); capped at 100 by market
 *    cap. Sector comes from the previous run's fundamentals.json sidecar
 *    when available, else 'Unknown'.
 *  - Yahoo v8 chart: current price + price timestamp + 52w high/low.
 *  - Yahoo v7 options: REAL implied_move_pct from the ATM straddle of the
 *    first expiration AFTER the earnings date (never a sector table).
 *    iv_rank: null — true IV rank needs historical IV, which no free keyless
 *    source provides. Documented; not faked.
 *  - Yahoo quoteSummary [assetProfile, earningsHistory, earningsTrend,
 *    recommendationTrend, financialData]: sector/industry + last-4-quarter
 *    EPS streak (beat/in-line/miss vs estimate, real) + current-quarter
 *    revenue/EPS estimates (earningsTrend period '0q', verified 2026-11-17:
 *    NVDA rev avg $108.71B / EPS 2.47) + analyst ratings
 *    (recommendationTrend period '0m': strongBuy+buy / hold / sell+strongSell;
 *    NVDA 47/14/1, matching the T3 Live template) + average price target
 *    (financialData targetMeanPrice; NVDA $267.65).
 *    revenue_result in the streak: null — no keyless source carries
 *    historical revenue *estimates* (flagged contract deviation, see README).
 *  - Yahoo v8 chart (range '2y'): current price + price timestamp + 52w
 *    high/low + YTD (vs prior year-end close) + from-52w-high, all from the
 *    same single call as the price. The 2y range (not 1y) also covers the
 *    oldest streak quarter's 30-trading-day reaction window.
 *  - STREAK REACTIONS — POPULATED (v2026-11-17c, verified 2026-11-17):
 *    report dates come from the Nasdaq calendar looped backwards
 *    (NVDA's 4 quarters found at 2025-11-19, 2026-02-25, 2026-05-20,
 *    2026-08-26). The Yahoo quote earnings endpoint 404s (both URL forms,
 *    full browser headers) and Yahoo chart events=earn returns zero
 *    earnings events, so the calendar is the only free source that
 *    carries past report dates. A persistent cache
 *    (earnings-report-dates.json, committed with the data files) holds
 *    ticker → report dates; the backfill loop runs only until every
 *    upcoming ticker has 4 cached dates, then never again (the past-60-day
 *    loop keeps the cache current). Matching: a streak quarter's report
 *    date is the earliest cached date in (quarter_end, quarter_end +
 *    90 days]. Reactions use the same baseline method as the reported
 *    rows (close on the report date; 1/7/30 trading days after). A
 *    quarter with no date in the window keeps null reactions — never
 *    fabricated. earningsHistory returns exactly 4 quarters, so the
 *    streak stays at 4 (no 8-quarter extension).
 *  - SEC EDGAR companyfacts (official): health_score from real fundamentals.
 *  - Yahoo search: dated news headlines + deterministic lexicon sentiment.
 *  - insider_signal / political_signal: computed from data/insiders.json and
 *    data/congress.json when those files exist and are fresh; else 'neutral'
 *    (="no signal detected", the contract's Signal type has no null).
 *
 * Scoring formulas (documented, deterministic, real inputs only):
 *  - health_score (5–98): 50 + clamp(revYoY% × 0.75, ±15)
 *      + clamp(netMargin% × 0.6, ±15) + leverage term
 *      (D/E<0.5:+10, <1:+5, <2:0, <3:−8, else:−15). Null if no fundamentals.
 *  - prob_up_pct (25–90): 50 + 7×beats + 2×in-lines − 8×misses (last 4 Qs).
 *  - conviction: round(0.5×prob_up + 0.5×health); null if either is null.
 *
 * Filters: US common-stock symbols, marketCap ≥ $2B, top 60 by market cap.
 * Every quote carries price_ts; data older than 2 trading days is dropped.
 *
 * Usage: OUT_DIR=/path/to/public/data [SEC_CONTACT_EMAIL=you@x.com] node fetch-earnings.mjs
 */
import fs from 'fs';
import path from 'path';
import { fileURLToPath } from 'url';
import { fetchJson } from './lib/http.mjs';
import { yahooChart, yahooOptions, yahooQuoteSummary, yahooNews } from './lib/yahoo.mjs';
import { tickerToCikMap } from './lib/sec.mjs';
import {
  healthScore, buildStreak, probUpFromStreak, contractMid, REV_TAGS,
} from './lib/scoring.mjs';
import {
  isoDate, addDays, parseMoney, unixToDate, msToIso,
  writeJsonAtomic, headlineSentiment, r2,
} from './lib/util.mjs';

const __dir = path.dirname(fileURLToPath(import.meta.url));
const OUT_DIR = process.env.OUT_DIR || path.join(__dir, 'data');
const WINDOW_DAYS = 14;
const PAST_DAYS = 60;
const MAX_PAST = 100;
const MIN_MKTCAP = 2e9;
const MAX_TICKERS = 60;
// Quotes older than this many calendar days are dropped, never scored.
// 4 days covers a normal weekend (Fri close → Mon morning = ~2.7d).
const STALE_DAYS = 4;

function capTier(m) {
  if (m >= 200e9) return 'Mega';
  if (m >= 10e9) return 'Large';
  if (m >= 2e9) return 'Mid';
  if (m >= 300e6) return 'Small';
  return 'Micro';
}

function midOf(c) {
  return contractMid(c);
}

/** Real implied move % from the ATM straddle of the first expiry after reportDate. */
async function impliedMovePct(ticker, reportDate) {
  let root;
  try {
    root = await yahooOptions(ticker);
  } catch (e) {
    if (e.status === 404) { console.warn(`[earnings] ${ticker}: no listed options (404) — implied_move null`); return null; }
    throw e;
  }
  if (!root) return null;
  const underlying = parseMoney(root?.quote?.regularMarketPrice);
  const exps = (root?.expirationDates || []).map(Number).filter(Number.isFinite);
  if (!underlying || !exps.length) return null;
  const reportTs = new Date(reportDate + 'T16:00:00Z').getTime() / 1000;
  const target = exps.find((x) => x > reportTs) || exps[0];
  let chain;
  try {
    chain = await yahooOptions(ticker, { date: target });
  } catch (e) {
    console.warn(`[earnings] ${ticker}: chain fetch failed for exp ${unixToDate(target)}: ${e.message}`);
    return null;
  }
  const calls = chain?.options?.[0]?.calls || [];
  const puts = chain?.options?.[0]?.puts || [];
  if (!calls.length || !puts.length) return null;
  const atmCall = calls.reduce((a, b) => (Math.abs(b.strike - underlying) < Math.abs(a.strike - underlying) ? b : a));
  const atmPut = puts.reduce((a, b) => (Math.abs(b.strike - underlying) < Math.abs(a.strike - underlying) ? b : a));
  const cMid = midOf(atmCall), pMid = midOf(atmPut);
  if (cMid == null || pMid == null) return null;
  return r2(((cMid + pMid) / underlying) * 100);
}

/* buildStreak / probUpFromStreak / healthScore live in lib/scoring.mjs
 * (shared with the EarningAnalysis repair script). */

/** Read a fresh JSON sidecar (insiders.json / congress.json) or null. */
function readFreshSidecar(name, maxAgeDays) {
  const p = path.join(OUT_DIR, name);
  try {
    const st = fs.statSync(p);
    if (Date.now() - st.mtimeMs > maxAgeDays * 86400000) {
      console.warn(`[earnings] sidecar ${name} is stale (> ${maxAgeDays}d) — signals default to neutral`);
      return null;
    }
    return JSON.parse(fs.readFileSync(p, 'utf8'));
  } catch {
    return null;
  }
}

// ── Nasdaq calendar fetch ─────────────────────────────────────────────────
// Since 2026-12-17 Nasdaq often stalls requests from GitHub's runners: each
// call hung for the full 30s default timeout, twice, before answering, which
// made this step take 80+ minutes. Short timeout + fewer retries, and after
// NASDAQ_MAX_FAIL_STREAK dates in a row fail outright we stop calling Nasdaq
// for the rest of the run (cached past days are used instead).
const NASDAQ_TIMEOUT_MS = 8000;
const NASDAQ_RETRIES = 2;
const NASDAQ_MAX_FAIL_STREAK = 3;
let nasdaqFailStreak = 0;
function nasdaqDown() { return nasdaqFailStreak >= NASDAQ_MAX_FAIL_STREAK; }
async function nasdaqCalendar(d, label) {
  if (nasdaqDown()) throw new Error('Nasdaq skipped for this run after repeated failures');
  try {
    const j = await fetchJson(`https://api.nasdaq.com/api/calendar/earnings?date=${d}`, {
      label, timeoutMs: NASDAQ_TIMEOUT_MS, retries: NASDAQ_RETRIES,
    });
    nasdaqFailStreak = 0;
    return j;
  } catch (e) {
    nasdaqFailStreak++;
    if (nasdaqDown()) console.error(`[earnings] Nasdaq failed ${nasdaqFailStreak} dates in a row — skipping further Nasdaq calls this run`);
    throw e;
  }
}

// Past calendar days don't change once results are in, so they are kept in
// a cache and only the last PAST_REFRESH_DAYS days (and any missing day) are
// fetched again. Rows keep only the fields this script reads.
const PAST_CAL_CACHE = 'earnings-past-calendar.json';
const PAST_REFRESH_DAYS = 3;
function slimCalRow(r) {
  return { symbol: r.symbol, name: r.name, marketCap: r.marketCap, eps: r.eps,
    epsForecast: r.epsForecast, surprise: r.surprise, time: r.time };
}

async function main() {
  const today = isoDate();
  console.log(`[earnings] rolling ${WINDOW_DAYS}-day window from ${today}`);

  // ── Step 1: Nasdaq calendar loop ──────────────────────────────────────────
  const rows = [];
  for (let i = 0; i < WINDOW_DAYS; i++) {
    const d = addDays(today, i);
    try {
      const j = await nasdaqCalendar(d, `nasdaq earnings calendar ${d}`);
      const rws = j?.data?.rows || [];
      console.log(`[earnings] ${d}: ${rws.length} rows`);
      for (const r of rws) rows.push({ ...r, _date: d });
    } catch (e) {
      console.error(`[earnings] calendar fetch FAILED for ${d}: ${e.message} — continuing with other dates`);
    }
  }
  console.log(`[earnings] ${rows.length} raw calendar rows`);

  // ── Step 2: filter + dedupe ──────────────────────────────────────────────
  const seen = new Map();
  for (const r of rows) {
    const symbol = String(r.symbol || '').trim().toUpperCase();
    if (!/^[A-Z]{1,5}$/.test(symbol)) continue;
    const mktCap = parseMoney(r.marketCap);
    if (mktCap == null || mktCap < MIN_MKTCAP) continue;
    if (seen.has(symbol)) continue;
    seen.set(symbol, {
      ticker: symbol,
      name: String(r.name || '').trim() || symbol,
      marketCap: mktCap,
      reporting_date: r._date,
      eps_est: parseMoney(r.epsForecast),
      report_time: r.time === 'time-pre-market' ? 'BMO' : r.time === 'time-after-hours' ? 'AMC' : 'UNKNOWN',
    });
  }
  const universe = [...seen.values()].sort((a, b) => b.marketCap - a.marketCap).slice(0, MAX_TICKERS);
  console.log(`[earnings] ${universe.length} tickers after filter (≥$${MIN_MKTCAP / 1e9}B mktcap, top ${MAX_TICKERS})`);

  const cikMap = await tickerToCikMap().catch((e) => {
    console.error(`[earnings] ticker→CIK map failed: ${e.message} — health scores will be null`);
    return {};
  });
  const insiders = readFreshSidecar('insiders.json', 3);
  const congress = readFreshSidecar('congress.json', 2);

  // ── Step 3: enrich ───────────────────────────────────────────────────────
  const entries = [];
  let staleDropped = 0;
  // Daily bars per upcoming ticker, kept for the Step 5 streak reactions.
  const barsByTicker = new Map();
  for (const u of universe) {
    console.log(`[earnings] enriching ${u.ticker} (${u.reporting_date} ${u.report_time})`);

    // Price + YTD + from-52w-high (all from the one 2y chart call; the 2y
    // range also covers the oldest streak quarter's 30d reaction window).
    let price = null, priceTs = null, ytdPct = null, fromHighPct = null;
    let bars = [];
    try {
      const ch = await yahooChart(u.ticker, { interval: '1d', range: '2y' });
      const meta = ch?.chart?.result?.[0]?.meta || {};
      const ts = ch?.chart?.result?.[0]?.timestamp || [];
      const closes = ch?.chart?.result?.[0]?.indicators?.quote?.[0]?.close || [];
      bars = [];
      for (let i = 0; i < ts.length; i++) {
        if (closes[i] != null) bars.push({ date: unixToDate(ts[i]), close: closes[i] });
      }
      const lastClose = bars.length ? bars[bars.length - 1].close : null;
      price = parseMoney(meta.regularMarketPrice) ?? (lastClose != null ? r2(lastClose) : null);
      if (ts.length) priceTs = msToIso(ts[ts.length - 1] * 1000);
      // YTD: price vs the last close of the prior calendar year.
      const prevYearEnd = `${new Date().getUTCFullYear() - 1}-12-31`;
      const yeBase = [...bars].reverse().find((b) => b.date <= prevYearEnd);
      if (price != null && yeBase && yeBase.close > 0) ytdPct = r2(((price / yeBase.close) - 1) * 100, 1);
      // From the highs: price vs the 52-week high from the same chart meta.
      const high52 = parseMoney(meta.fiftyTwoWeekHigh);
      if (price != null && high52 && high52 > 0) fromHighPct = r2(((price / high52) - 1) * 100, 1);
      if (priceTs && (Date.now() - new Date(priceTs).getTime()) / 86400000 > STALE_DAYS) {
        console.warn(`[earnings] ${u.ticker}: quote older than ${STALE_DAYS}d (${priceTs}) — dropping ticker`);
        staleDropped++;
        continue;
      }
    } catch (e) {
      console.error(`[earnings] ${u.ticker}: chart fetch failed: ${e.message} — price will be null`);
    }
    // Keep the bars for the Step 5 streak reactions.
    if (bars.length) barsByTicker.set(u.ticker, bars);

    // Options-implied move (real chain math)
    let impliedMove = null;
    try {
      impliedMove = await impliedMovePct(u.ticker, u.reporting_date);
    } catch (e) {
      console.error(`[earnings] ${u.ticker}: implied-move computation failed: ${e.message}`);
    }

    // Sector + EPS streak + estimates + ratings + target (one quoteSummary call).
    let sector = null, industry = null, streak = [];
    let revEstB = null, ratingsBuy = null, ratingsHold = null, ratingsSell = null;
    let targetMean = null, targetAnalysts = null;
    try {
      const qs = await yahooQuoteSummary(u.ticker, ['assetProfile', 'earningsHistory', 'earningsTrend', 'recommendationTrend', 'financialData']);
      sector = qs?.assetProfile?.sector || null;
      industry = qs?.assetProfile?.industry || null;
      streak = buildStreak(qs?.earningsHistory?.history).map((q) => ({
        ...q,
        // CONTRACT DEVIATION (documented in PIPELINE_README): no keyless
        // source provides historical revenue *estimates*, so revenue
        // beat/miss cannot be computed honestly — null, never filler.
        revenue_result: null,
      }));
      // Current-quarter revenue estimate: earningsTrend period '0q',
      // revenueEstimate.avg (raw dollars) → billions. Verified 2026-11-17
      // (NVDA $108.71B, 42 analysts; AAPL $156.43B; MSFT $96.69B).
      const trend0q = (qs?.earningsTrend?.trend || []).find((t) => t?.period === '0q');
      const revAvg = trend0q?.revenueEstimate?.avg?.raw;
      if (Number.isFinite(revAvg) && revAvg > 0) revEstB = r2(revAvg / 1e9, 2);
      // Analyst ratings: recommendationTrend period '0m' carries PLAIN
      // counts (not {raw} objects). T3-style fold: buy = strongBuy + buy,
      // sell = sell + strongSell. Verified 2026-11-17 (NVDA 47/14/1).
      const rec0m = (qs?.recommendationTrend?.trend || []).find((t) => t?.period === '0m');
      const n = (x) => (Number.isFinite(x) ? x : null);
      if (rec0m && (n(rec0m.strongBuy) != null || n(rec0m.buy) != null || n(rec0m.hold) != null || n(rec0m.sell) != null || n(rec0m.strongSell) != null)) {
        ratingsBuy = (n(rec0m.strongBuy) ?? 0) + (n(rec0m.buy) ?? 0);
        ratingsHold = n(rec0m.hold);
        ratingsSell = (n(rec0m.sell) ?? 0) + (n(rec0m.strongSell) ?? 0);
      }
      // Average price target + analyst count.
      const tm = qs?.financialData?.targetMeanPrice?.raw;
      if (Number.isFinite(tm) && tm > 0) targetMean = r2(tm, 2);
      const na = qs?.financialData?.numberOfAnalystOpinions?.raw;
      if (Number.isFinite(na) && na > 0) targetAnalysts = Math.round(na);
    } catch (e) {
      console.error(`[earnings] ${u.ticker}: quoteSummary failed: ${e.message} — sector/streak/estimates null`);
    }

    // Fundamentals → health
    const health = await healthScore(u.ticker, cikMap);
    const probUp = probUpFromStreak(streak);
    const conviction = probUp != null && health != null ? Math.round(0.5 * probUp + 0.5 * health) : null;

    // News
    let news = [];
    try {
      const items = await yahooNews(u.ticker, 5);
      news = items
        .filter((n) => String(n.title || '').toUpperCase().includes(u.ticker))
        .slice(0, 3)
        .map((n) => ({
          date: n.providerPublishTime ? unixToDate(n.providerPublishTime) : today,
          headline: String(n.title || '').slice(0, 110),
          source: String(n.publisher || 'Yahoo Finance'),
          sentiment: headlineSentiment(n.title),
        }));
    } catch (e) {
      console.error(`[earnings] ${u.ticker}: news fetch failed: ${e.message}`);
    }

    // Signals from sidecars
    let insiderSignal = 'neutral';
    if (insiders) {
      const recent = insiders.filter(
        (t) => t.ticker === u.ticker && t.transaction_date && Math.abs(daysBetweenSafe(t.transaction_date, today)) <= 7
      );
      const buyers = new Set(recent.filter((t) => t.transaction_code === 'P').map((t) => t.owner_name));
      const sellers = new Set(recent.filter((t) => t.transaction_code === 'S').map((t) => t.owner_name));
      if (buyers.size >= 2) insiderSignal = 'bullish';
      else if (sellers.size >= 3) insiderSignal = 'bearish';
    }
    let politicalSignal = 'neutral';
    if (congress) {
      const recent = congress.filter(
        (t) => t.ticker === u.ticker && t.disclosed_date && daysBetweenSafe(t.disclosed_date, today) <= 14 && daysBetweenSafe(t.disclosed_date, today) >= 0
      );
      const buyers = new Set(recent.filter((t) => t.trade_type === 'buy').map((t) => t.member));
      const sellers = new Set(recent.filter((t) => t.trade_type === 'sell').map((t) => t.member));
      if (buyers.size >= 2) politicalSignal = 'bullish';
      else if (sellers.size >= 2) politicalSignal = 'bearish';
    }

    entries.push({
      ticker: u.ticker,
      name: u.name,
      sector: sector || 'Unknown',
      industry: industry || 'Unknown',
      cap_tier: capTier(u.marketCap),
      reporting_date: u.reporting_date,
      report_time: u.report_time,
      status: 'upcoming',
      eps_est: u.eps_est,
      eps_actual: null, // reports in the future in a forward calendar
      surprise_pct: null,
      rev_est_b: revEstB, // Yahoo earningsTrend 0q revenueEstimate.avg (verified 2026-11-17)
      rev_actual_b: null,
      ytd_pct: ytdPct, // vs prior year-end close, from the 1y chart call
      from_high_pct: fromHighPct, // vs 52w high, from the 1y chart meta
      ratings_buy: ratingsBuy,
      ratings_hold: ratingsHold,
      ratings_sell: ratingsSell,
      target_mean: targetMean,
      target_analysts: targetAnalysts,
      current_price: price,
      price_ts: priceTs,
      implied_move_pct: impliedMove,
      iv_rank: null, // true IV rank needs historical IV — no free keyless source (documented)
      health_score: health,
      prob_up_pct: probUp,
      conviction,
      streak,
      insider_signal: insiderSignal,
      political_signal: politicalSignal,
      news,
      // Post-earnings performance: upcoming rows have none yet.
      baseline_price: null,
      baseline_date: null,
      perf_1d_pct: null,
      perf_1d_date: null,
      perf_7d_pct: null,
      perf_7d_date: null,
      perf_30d_pct: null,
      perf_30d_date: null,
      perf_to_date_pct: null,
      perf_as_of: null,
    });
  }

  // ── Step 4: past 60 days — reported earnings + price reaction ──────────
  // Nasdaq past-date rows carry the actual EPS (`eps`) and surprise %.
  // Performance is measured from the close on the report date (or the last
  // close before it when the report fell on a non-trading day).
  const pastRows = [];
  let pastCal = { as_of: null, days: {} };
  try {
    const c = JSON.parse(fs.readFileSync(path.join(OUT_DIR, PAST_CAL_CACHE), 'utf8'));
    if (c?.days && typeof c.days === 'object') pastCal = c;
  } catch {
    // No cache yet — this run fills it.
  }
  const pastCutoff = addDays(today, -PAST_DAYS);
  let pastFetched = 0, pastCached = 0;
  for (let i = 1; i <= PAST_DAYS; i++) {
    const d = addDays(today, -i);
    const cached = pastCal.days[d];
    let rws = null;
    if (cached && i > PAST_REFRESH_DAYS) {
      rws = cached;
      pastCached++;
    } else {
      try {
        const j = await nasdaqCalendar(d, `nasdaq earnings calendar (past) ${d}`);
        rws = (j?.data?.rows || []).map(slimCalRow);
        pastCal.days[d] = rws;
        pastFetched++;
        console.log(`[earnings] past ${d}: ${rws.length} rows`);
      } catch (e) {
        if (cached) {
          rws = cached;
          pastCached++;
          console.warn(`[earnings] past ${d}: fetch failed (${e.message}) — using cached rows`);
        } else {
          console.error(`[earnings] past calendar fetch FAILED for ${d}: ${e.message} — continuing`);
        }
      }
    }
    for (const r of rws || []) pastRows.push({ ...r, _date: d });
  }
  for (const d of Object.keys(pastCal.days)) if (d < pastCutoff) delete pastCal.days[d];
  pastCal.as_of = new Date().toISOString();
  writeJsonAtomic(path.join(OUT_DIR, PAST_CAL_CACHE), pastCal);
  console.log(`[earnings] past calendar: ${pastFetched} days fetched, ${pastCached} from cache`);
  const pastSeen = new Map();
  for (const r of pastRows) {
    const symbol = String(r.symbol || '').trim().toUpperCase();
    if (!/^[A-Z]{1,5}$/.test(symbol)) continue;
    const mktCap = parseMoney(r.marketCap);
    if (mktCap == null || mktCap < MIN_MKTCAP) continue;
    const epsActual = parseMoney(r.eps);
    if (epsActual == null) continue; // not actually reported yet in the feed
    if (pastSeen.has(symbol)) continue;
    pastSeen.set(symbol, {
      ticker: symbol,
      name: String(r.name || '').trim() || symbol,
      marketCap: mktCap,
      reporting_date: r._date,
      eps_est: parseMoney(r.epsForecast),
      eps_actual: epsActual,
      surprise_pct: parseMoney(r.surprise),
      report_time: r.time === 'time-pre-market' ? 'BMO' : r.time === 'time-after-hours' ? 'AMC' : 'UNKNOWN',
    });
  }
  const pastUniverse = [...pastSeen.values()]
    .sort((a, b) => b.marketCap - a.marketCap)
    .slice(0, MAX_PAST);
  console.log(`[earnings] ${pastUniverse.length} past tickers (≥$${MIN_MKTCAP / 1e9}B mktcap, top ${MAX_PAST})`);

  // Sector / industry from the previous run's fundamentals (fresh ≤7d).
  let fundMap = {};
  try {
    const f = JSON.parse(fs.readFileSync(path.join(OUT_DIR, 'fundamentals.json'), 'utf8'));
    const ageDays = f?.as_of ? (Date.now() - new Date(f.as_of).getTime()) / 86400000 : 999;
    if (ageDays <= 7 && f?.fundamentals) fundMap = f.fundamentals;
  } catch {
    // No usable fundamentals sidecar — sectors stay 'Unknown'.
  }

  for (const u of pastUniverse) {
    console.log(`[earnings] past ${u.ticker} (reported ${u.reporting_date})`);
    let bars = [];
    try {
      const ch = await yahooChart(u.ticker, { interval: '1d', range: '6mo' });
      const ts = ch?.chart?.result?.[0]?.timestamp || [];
      const closes = ch?.chart?.result?.[0]?.indicators?.quote?.[0]?.close || [];
      for (let i = 0; i < ts.length; i++) {
        if (closes[i] == null) continue;
        bars.push({ date: unixToDate(ts[i]), close: r2(closes[i]), ts: ts[i] });
      }
    } catch (e) {
      console.error(`[earnings] past ${u.ticker}: chart fetch failed: ${e.message} — perf null`);
    }
    // Baseline: last close on or before the report date.
    let baseIdx = -1;
    for (let i = 0; i < bars.length; i++) {
      if (bars[i].date <= u.reporting_date) baseIdx = i;
      else break;
    }
    const base = baseIdx >= 0 ? bars[baseIdx] : null;
    const closeAt = (n) => {
      if (!base || baseIdx + n >= bars.length) return null;
      return bars[baseIdx + n];
    };
    const pct = (b) => (base && b && base.close > 0 ? r2(((b.close / base.close) - 1) * 100, 1) : null);
    const d1 = closeAt(1), d7 = closeAt(7), d30 = closeAt(30);
    const last = bars.length ? bars[bars.length - 1] : null;
    const fund = fundMap[u.ticker] || {};
    entries.push({
      ticker: u.ticker,
      name: fund.name || u.name,
      sector: fund.sector || 'Unknown',
      industry: fund.industry || 'Unknown',
      cap_tier: capTier(u.marketCap),
      reporting_date: u.reporting_date,
      report_time: u.report_time,
      status: 'reported',
      eps_est: u.eps_est,
      eps_actual: u.eps_actual,
      surprise_pct: u.surprise_pct,
      rev_est_b: null,
      rev_actual_b: null,
      ytd_pct: null, // lean past rows: no 1y chart enrichment (see header)
      from_high_pct: null,
      ratings_buy: null,
      ratings_hold: null,
      ratings_sell: null,
      target_mean: null,
      target_analysts: null,
      current_price: last ? last.close : null,
      price_ts: last ? msToIso(last.ts * 1000) : null,
      implied_move_pct: null, // post-report: the options-implied move is meaningless
      iv_rank: null,
      health_score: null, // lean past rows: no SEC enrichment (see header)
      prob_up_pct: null,
      conviction: null,
      streak: [],
      insider_signal: 'neutral',
      political_signal: 'neutral',
      news: [],
      baseline_price: base ? base.close : null,
      baseline_date: base ? base.date : null,
      perf_1d_pct: pct(d1),
      perf_1d_date: d1 ? d1.date : null,
      perf_7d_pct: pct(d7),
      perf_7d_date: d7 ? d7.date : null,
      perf_30d_pct: pct(d30),
      perf_30d_date: d30 ? d30.date : null,
      perf_to_date_pct: pct(last),
      perf_as_of: last ? last.date : null,
    });
  }
  console.log(`[earnings] past entries added: ${pastUniverse.length}`);

  // ── Step 5: streak reactions — report dates + 1D/7D/30D moves ──────────
  // Report dates come from the Nasdaq calendar (see header). The cache
  // persists across runs; the backfill loop below runs only until every
  // upcoming ticker has 4 cached dates, then never again.
  const REPORT_DATE_CACHE = 'earnings-report-dates.json';
  const MAX_BACKFILL_DAYS = 400;
  const BACKFILL_START_DAYS = 61; // past-60 loop already covered 1..60
  let reportDateCache = { as_of: null, tickers: {} };
  try {
    const c = JSON.parse(fs.readFileSync(path.join(OUT_DIR, REPORT_DATE_CACHE), 'utf8'));
    if (c?.tickers && typeof c.tickers === 'object') reportDateCache = c;
  } catch {
    // No cache yet — the backfill below builds it.
  }
  const cacheAdd = (ticker, date) => {
    if (!ticker || !/^\d{4}-\d{2}-\d{2}$/.test(date || '')) return;
    const arr = reportDateCache.tickers[ticker] || (reportDateCache.tickers[ticker] = []);
    if (!arr.includes(date)) { arr.push(date); arr.sort().reverse(); }
    if (arr.length > 12) arr.length = 12;
  };
  // Merge Step 4's past rows (already fetched — no extra requests).
  for (const r of pastRows) cacheAdd(String(r.symbol || '').trim().toUpperCase(), r._date);
  const upcomingEntries = entries.filter((e) => e.status === 'upcoming');
  // Since Dec 17 each Nasdaq call can take ~20s, and a ticker with fewer than
  // 4 reports on record (a recent listing) kept the full 340-day walk running
  // on every run (Dec 24-25: ~2 hours). The walk now does at most
  // BACKFILL_DAYS_PER_RUN days per run, resumes where it stopped next run, and
  // once a full walk ends, tickers still short are not walked for again for
  // BACKFILL_RECHECK_DAYS.
  const BACKFILL_DAYS_PER_RUN = 20;
  const BACKFILL_RECHECK_DAYS = 30;
  const bf = reportDateCache.backfill && typeof reportDateCache.backfill === 'object'
    ? reportDateCache.backfill : { next: BACKFILL_START_DAYS, checked: {} };
  bf.checked = bf.checked || {};
  reportDateCache.backfill = bf;
  const daysSince = (iso) => (Date.parse(today) - Date.parse(iso)) / 86400000;
  for (const [t, d] of Object.entries(bf.checked)) if (daysSince(d) >= BACKFILL_RECHECK_DAYS) delete bf.checked[t];
  const short = (e) => (reportDateCache.tickers[e.ticker] || []).length < 4;
  const needsBackfill = () => upcomingEntries.some((e) => short(e) && !bf.checked[e.ticker]);
  if (needsBackfill()) {
    const start = Number.isInteger(bf.next) && bf.next >= BACKFILL_START_DAYS ? bf.next : BACKFILL_START_DAYS;
    const end = Math.min(start + BACKFILL_DAYS_PER_RUN - 1, MAX_BACKFILL_DAYS);
    console.log(`[earnings] report-date cache incomplete — backfilling days -${start}..-${end} from Nasdaq calendar…`);
    let i = start;
    for (; i <= end && needsBackfill() && !nasdaqDown(); i++) {
      const d = addDays(today, -i);
      try {
        const j = await nasdaqCalendar(d, `nasdaq earnings calendar (backfill) ${d}`);
        for (const r of j?.data?.rows || []) {
          cacheAdd(String(r.symbol || '').trim().toUpperCase(), d);
        }
      } catch (e) {
        console.error(`[earnings] backfill fetch FAILED for ${d}: ${e.message} — continuing`);
      }
    }
    bf.next = i;
    if (!needsBackfill() || i > MAX_BACKFILL_DAYS) {
      // Walk finished: tickers still short have fewer reports than we look for.
      for (const e of upcomingEntries) if (short(e)) bf.checked[e.ticker] = today;
      bf.next = BACKFILL_START_DAYS;
    }
    console.log(`[earnings] backfill stopped at day -${i - 1}; next run starts at -${bf.next} (cache: ${Object.keys(reportDateCache.tickers).length} tickers)`);
  }
  // Prune dates older than the backfill window so the cache stays small.
  const pruneCutoff = addDays(today, -MAX_BACKFILL_DAYS - 30);
  for (const [t, arr] of Object.entries(reportDateCache.tickers)) {
    reportDateCache.tickers[t] = arr.filter((d) => d >= pruneCutoff);
    if (!reportDateCache.tickers[t].length) delete reportDateCache.tickers[t];
  }
  reportDateCache.as_of = new Date().toISOString();
  writeJsonAtomic(path.join(OUT_DIR, REPORT_DATE_CACHE), reportDateCache);
  console.log(`[earnings] report-date cache: ${Object.keys(reportDateCache.tickers).length} tickers`);

  // Attach report dates + reactions to each upcoming entry's streak.
  // Matching: the earliest cached date in (quarter_end, quarter_end + 90d].
  // Reactions use the same baseline method as the reported rows (close on
  // the report date; 1/7/30 trading days after). No date in the window →
  // null reactions, never fabricated.
  let streaksWithReactions = 0, streakQuartersWithReactions = 0;
  for (const e of upcomingEntries) {
    const bars = barsByTicker.get(e.ticker) || [];
    for (const q of e.streak) {
      if (!q.quarter_end) continue;
      const windowEnd = addDays(q.quarter_end, 90);
      const dates = (reportDateCache.tickers[e.ticker] || [])
        .filter((d) => d > q.quarter_end && d <= windowEnd)
        .sort();
      if (!dates.length) continue;
      const reportDate = dates[0];
      let baseIdx = -1;
      for (let i = 0; i < bars.length; i++) {
        if (bars[i].date <= reportDate) baseIdx = i;
        else break;
      }
      if (baseIdx < 0) continue;
      const base = bars[baseIdx];
      const closeAt = (n) => (baseIdx + n < bars.length ? bars[baseIdx + n] : null);
      const pct = (b) => (base && b && base.close > 0 ? r2(((b.close / base.close) - 1) * 100, 1) : null);
      q.report_date = reportDate;
      q.perf_1d_pct = pct(closeAt(1));
      q.perf_7d_pct = pct(closeAt(7));
      q.perf_30d_pct = pct(closeAt(30));
      streakQuartersWithReactions++;
    }
    if (e.streak.some((q) => q.report_date)) streaksWithReactions++;
  }
  console.log(`[earnings] streak reactions: ${streaksWithReactions}/${upcomingEntries.length} tickers, ${streakQuartersWithReactions} quarters`);

  entries.sort((a, b) =>
    a.reporting_date !== b.reporting_date
      ? a.reporting_date < b.reporting_date ? -1 : 1
      : 0
  );
  console.log(`[earnings] wrote ${entries.length} entries (dropped ${staleDropped} stale)`);
  writeJsonAtomic(path.join(OUT_DIR, 'earnings.json'), entries);
}

function daysBetweenSafe(a, b) {
  try {
    return Math.round((new Date(b + 'T12:00:00Z') - new Date(a + 'T12:00:00Z')) / 86400000);
  } catch {
    return 9999;
  }
}

main().catch((e) => {
  console.error(`[earnings] FATAL: ${e.message}`);
  process.exit(1);
});
