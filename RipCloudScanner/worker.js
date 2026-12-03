// RipCloudScanner — scan worker (classic Web Worker, keeps the page responsive).
// 1. Loads the vendored Pyodide (Python in the browser) and the replica's own Python files from ./py/.
//    The rules are the same Python the RipCloudScanner GitHub job runs; nothing is re-written in JS.
// 2. Fetches Schwab bars through TradeDesk's proxy with the signed-in user's Supabase JWT
//    (the proxy key is never in the browser), paced under Schwab's per-app rate limit.
// 3. Caches history in IndexedDB so a repeat visit on the same day only fetches today's new 1-minute bars.
// Messages in:  {type:"scan", jwt, tickers, cfg, full}   {type:"jwt", jwt}
// Messages out: {type:"stage"|"progress"|"result"|"error", ...}
"use strict";
importScripts("./vendor/pyodide/pyodide.js");

const PY_FILES = ["data.py", "scanner.py", "tabs.py", "universe.py", "tv.py", "web_entry.py"];
const PY_VER = "2026-12-03a"; // bump when ./py changes so browsers fetch the new files
let py = null, we = null, booting = null;
let JWT = null;
const pushed = new Map(); // ticker -> savedAt of what Python currently holds

const post = (m) => self.postMessage(m);
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

async function boot() {
  if (we) return;
  if (booting) return booting;
  booting = (async () => {
    post({ type: "stage", text: "Loading the scanner engine (first visit downloads about 50 MB, then it is cached)…" });
    py = await loadPyodide({ indexURL: new URL("./vendor/pyodide/", self.location.href).href });
    await py.loadPackage(["numpy", "pandas", "python-dateutil", "pytz", "six", "tzdata"]);
    py.FS.mkdir("/rcs");
    for (const f of PY_FILES) {
      const r = await fetch(`./py/${f}?v=${PY_VER}`, { cache: "no-cache" });
      if (!r.ok) throw new Error(`Could not load scanner file ${f} (HTTP ${r.status})`);
      py.FS.writeFile(`/rcs/${f}`, await r.text());
    }
    py.runPython("import sys; sys.path.insert(0, '/rcs')");
    we = py.pyimport("web_entry");
  })();
  try { await booting; } finally { booting = null; }
}

// ---------------------------------------------------------------- time helpers (ET)
const ET_FMT = new Intl.DateTimeFormat("en-CA", { timeZone: "America/New_York", year: "numeric", month: "2-digit", day: "2-digit" });
const etDay = (ms) => ET_FMT.format(new Date(ms)); // "YYYY-MM-DD"

// ---------------------------------------------------------------- IndexedDB cache
let dbp = null;
function db() {
  if (!dbp) dbp = new Promise((res, rej) => {
    const r = indexedDB.open("ripcloudscanner", 1);
    r.onupgradeneeded = () => r.result.createObjectStore("bars", { keyPath: "ticker" });
    r.onsuccess = () => res(r.result);
    r.onerror = () => rej(r.error);
  }).catch(() => null); // private mode etc.: run without a cache
  return dbp;
}
async function cacheGet(t) {
  const d = await db();
  if (!d) return null;
  return new Promise((res) => {
    const q = d.transaction("bars").objectStore("bars").get(t);
    q.onsuccess = () => res(q.result || null);
    q.onerror = () => res(null);
  });
}
async function cachePut(rec) {
  const d = await db();
  if (!d) return;
  return new Promise((res) => {
    const tx = d.transaction("bars", "readwrite");
    tx.objectStore("bars").put(rec);
    tx.oncomplete = () => res();
    tx.onerror = () => res();
    tx.onabort = () => res();
  });
}

// ---------------------------------------------------------------- Schwab proxy
class ProxyError extends Error { constructor(code, msg) { super(msg); this.code = code; } }
const schwabSymbol = (t) => {
  t = t.trim().toUpperCase();
  if (t.startsWith("^")) t = "$" + t.slice(1);
  return t.replace("-", "/");
};
let lastCall = 0;
let calls = 0;
async function proxyGet(cfg, params) {
  for (let attempt = 0; attempt < 4; attempt++) {
    const wait = lastCall + cfg.PACE_MS - Date.now();
    if (wait > 0) await sleep(wait);
    lastCall = Date.now();
    calls++;
    let res;
    try {
      res = await fetch(`${cfg.SCHWAB_PROXY_URL}?${new URLSearchParams(params)}`, {
        headers: { Authorization: `Bearer ${JWT}` }, cache: "no-store",
      });
    } catch (e) {
      if (attempt === 3) throw new ProxyError("NETWORK", "Could not reach the Schwab connection: " + e.message);
      await sleep(1500 * (attempt + 1));
      continue;
    }
    if (res.status === 503) {
      const body = await res.json().catch(() => null);
      if (body && body.status === "reauth_needed") throw new ProxyError("SCHWAB_REAUTH", "Schwab needs a fresh sign-in (its 7-day login expired).");
    }
    if (res.status === 401) throw new ProxyError("AUTH", "Your sign-in expired. Reload the page and sign in again.");
    if (res.status === 403) throw new ProxyError("FORBIDDEN", "This account doesn't have access to the Schwab connection.");
    if (res.status === 429 || res.status >= 500) { await sleep(4000 * (attempt + 1)); continue; }
    if (!res.ok) throw new ProxyError("HTTP", `Schwab connection answered HTTP ${res.status}`);
    return res.json();
  }
  throw new ProxyError("BUSY", "The Schwab connection is busy (rate limit). Try again in a minute.");
}
function candlesToFlat(json) {
  const c = Array.isArray(json && json.candles) ? json.candles : [];
  const rows = c.filter((x) => typeof x.datetime === "number" && typeof x.close === "number")
    .sort((a, b) => a.datetime - b.datetime);
  const out = new Float64Array(rows.length * 6);
  rows.forEach((x, i) => {
    out.set([x.datetime, x.open ?? x.close, x.high ?? x.close, x.low ?? x.close, x.close, x.volume ?? 0], i * 6);
  });
  return out;
}
async function history(cfg, t, p) {
  return candlesToFlat(await proxyGet(cfg, { history: schwabSymbol(t), needExtendedHoursData: "true", ...p }));
}
// merge two flat bar arrays by timestamp (b wins), keep rows with ts >= minTs
function merge(a, b, minTs) {
  const m = new Map();
  for (const arr of [a, b]) for (let i = 0; i < arr.length; i += 6) m.set(arr[i], arr.subarray(i, i + 6));
  const keys = [...m.keys()].filter((k) => k >= minTs).sort((x, y) => x - y);
  const out = new Float64Array(keys.length * 6);
  keys.forEach((k, i) => out.set(m.get(k), i * 6));
  return out;
}
function dropDay(arr, day) { // remove rows whose ET date is `day` (today's daily bar is rebuilt from 1m bars)
  const keep = [];
  for (let i = 0; i < arr.length; i += 6) if (etDay(arr[i]) !== day) keep.push(arr.subarray(i, i + 6));
  const out = new Float64Array(keep.length * 6);
  keep.forEach((r, i) => out.set(r, i * 6));
  return out;
}

async function refreshTicker(cfg, t, full) {
  const now = Date.now();
  const today = etDay(now);
  let rec = await cacheGet(t);
  const minM1 = now - cfg.M1_DAYS * 86400000;
  if (!rec || rec.day !== today || full) {
    const m1 = await history(cfg, t, { frequencyType: "minute", frequency: "1", startDate: String(minM1), endDate: String(now) });
    const m5 = await history(cfg, t, { frequencyType: "minute", frequency: "30", startDate: String(now - cfg.M30_DAYS * 86400000), endDate: String(now), needExtendedHoursData: "false" });
    const d1 = dropDay(await history(cfg, t, { periodType: "year", period: "1", frequencyType: "daily", frequency: "1", needExtendedHoursData: "false" }), today);
    rec = { ticker: t, day: today, m1, m5, d1, savedAt: now };
  } else {
    const last = rec.m1.length ? rec.m1[rec.m1.length - 6] : minM1;
    const fresh = await history(cfg, t, { frequencyType: "minute", frequency: "1", startDate: String(last - 120000), endDate: String(now) });
    rec = { ...rec, m1: merge(rec.m1, fresh, minM1), savedAt: now };
  }
  await cachePut(rec);
  return rec;
}

// ---------------------------------------------------------------- scan
let scanning = false;
async function scan(msg) {
  if (scanning) return;
  scanning = true;
  const cfg = msg.cfg;
  JWT = msg.jwt;
  calls = 0;
  const t0 = Date.now();
  try {
    const enginePromise = boot(); // engine downloads while bars are fetched
    enginePromise.catch(() => {});
    const tickers = msg.tickers;
    const recs = new Map();
    const failed = [];
    for (let i = 0; i < tickers.length; i++) {
      const t = tickers[i];
      post({ type: "progress", done: i, total: tickers.length, ticker: t });
      try {
        recs.set(t, await refreshTicker(cfg, t, msg.full));
      } catch (e) {
        if (e instanceof ProxyError && e.code !== "HTTP" && e.code !== "NETWORK") throw e;
        failed.push(t);
      }
    }
    post({ type: "progress", done: tickers.length, total: tickers.length, ticker: "" });
    post({ type: "stage", text: "Running the scanner rules…" });
    await enginePromise;
    // hand the bars to Python (only what changed since the last scan)
    const want = new Set(tickers);
    const gone = [...pushed.keys()].filter((t) => !want.has(t));
    if (gone.length) { we.drop(JSON.stringify(gone)); gone.forEach((t) => pushed.delete(t)); }
    let lastTs = 0;
    for (const [t, r] of recs) {
      if (pushed.get(t) !== r.savedAt) {
        we.set_flat(t, "m1", r.m1);
        we.set_flat(t, "m5", r.m5);
        we.set_flat(t, "d1", r.d1);
        pushed.set(t, r.savedAt);
      }
      if (r.m1.length) lastTs = Math.max(lastTs, r.m1[r.m1.length - 6]);
    }
    const spy = recs.get("SPY");
    if (spy && spy.m1.length) lastTs = spy.m1[spy.m1.length - 6]; // the market's clock, not a stray late print
    if (!recs.size) throw new ProxyError("EMPTY", "Schwab returned no bars for any ticker.");
    // Live when the latest bar is from today; otherwise show the scan as of the last session's final bar.
    const now = Date.now();
    const live = etDay(lastTs) === etDay(now);
    // msg.asof replays an earlier moment (page URL ?asof=...), for checking the replica against a past stream.
    const asofIso = msg.asof || (live ? null : new Date(lastTs + 60000).toISOString());
    const out = JSON.parse(we.run(asofIso));
    post({ type: "result", data: out, live: live && !msg.asof, replay: !!msg.asof, failed, calls, seconds: Math.round((Date.now() - t0) / 1000), scannedAt: now });
  } catch (e) {
    post({ type: "error", code: e.code || "ERROR", message: e.message || String(e) });
  } finally {
    scanning = false;
  }
}

self.onmessage = (ev) => {
  const m = ev.data || {};
  if (m.type === "jwt") JWT = m.jwt;
  else if (m.type === "scan") scan(m);
  else if (m.type === "selftest") {
    // Diagnostics (selftest.html): load the engine and run it on no data. No sign-in, no Schwab calls.
    const t0 = Date.now();
    boot().then(() => {
      const out = JSON.parse(we.run("2026-12-02T15:18:00-05:00"));
      post({ type: "selftest", ok: true, seconds: (Date.now() - t0) / 1000, tabs: out.order.length, regime: out.regime.name,
        python: py.runPython("import sys; sys.version.split()[0]"), pandas: py.runPython("import pandas; pandas.__version__") });
    }).catch((e) => post({ type: "selftest", ok: false, message: e.message || String(e) }));
  }
  else if (m.type === "warm") boot().catch((e) => post({ type: "error", code: "ENGINE", message: "The scanner engine failed to load: " + e.message }));
};
