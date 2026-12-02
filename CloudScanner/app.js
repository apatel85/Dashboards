// CloudScanner — UI + auth + feed orchestration (static site, no build step).
// Login-gated like TradeDesk: Supabase Auth (Google + email magic link) and
// the SAME invite list (public.tradedesk_invites). The Schwab proxy key is
// NEVER sent from this page; the browser sends only the user's Supabase JWT.
// Supabase SDK is vendored (vendor/supabase-2.117.3.js, exact version from
// TradeDesk's package-lock, tarball sha512 verified) — no CDN at runtime.
if (!window.supabase || typeof window.supabase.createClient !== "function") {
  document.getElementById("app").innerHTML = '<p style="padding:24px">CloudScanner failed to load: the Supabase library did not load. Check your connection and hard-refresh the page.</p>';
  throw new Error("Supabase library failed to load");
}
const { createClient } = window.supabase;
import {
  etClock, etTimeOnly, r2,
  runScanFromFeed, schwabFeed, yahooFeed, validateSnapshot,
} from "./scanner.js";

const CFG = window.CLOUDSCANNER_CONFIG;
const supabase = createClient(CFG.SUPABASE_URL, CFG.SUPABASE_ANON_KEY);
const LS_WATCHLIST = "cloudscanner.watchlist.v1";
const LS_LOG = "cloudscanner.validation.v1";

const LISTS = [
  { key: "cloudHighs", name: "CLOUD HIGHS", streamCount: "17–24",
    rule: "Price above every cloud and pressing the RTH high. Sorted by pace RVOL 1.5x and a… [TRUNCATED — remainder unknown]. Replica implements the legible part: above the 10m 5/12, 10m 34/50, 1H 34/50, daily 20/21 and daily 50/55 cloud tops, pressing = within 1% of the RTH high [ASSUMED], sorted by RVOL pace. The 1.5x figure is not applied as a filter — it sits in the truncated remainder.",
    ruleTag: "OBSERVED ON STREAM (PARTIAL)" },
  { key: "gapDownFade", name: "Gap Down & Fade", streamCount: "9",
    rule: "Gap down vs prior close with price under the 10m 5/12 — opening pops meeting supply. Gap threshold [ASSUMED: ≤ −1%]. Concept: Ripster Education gap-down lessons (shorts under the 10m cloud after rejection).",
    ruleTag: "CONCEPT CONFIRMED · THRESHOLD ASSUMED" },
  { key: "curls", name: "5/12 Curls", streamCount: "11",
    rule: "The 5 EMA flattens and curls back up through the 12 — checked as a 5-over-12 cross within the last 3 closed 10m bars, candles holding over the cloud. Failed curl = close back under. Confirmed: Ripster Education, 5-12 Curl guide.",
    ruleTag: "CONFIRMED — RIPSTER EDUCATION" },
  { key: "holds", name: "5/12 Holds", streamCount: "113",
    rule: "Price riding the 5/12 fluid trendline: the last 3 closed 10m bars all closed above the 5/12 cloud. Rip's rule: hold a long while the 10-minute candle rides it, exit on a 10-minute close under it. Confirmed: Ripster Education, EMA Clouds guide.",
    ruleTag: "CONFIRMED — RIPSTER EDUCATION" },
  { key: "reclaim", name: "34/50 Reclaim", streamCount: "8",
    rule: "Price closed back above the 10m 34/50 cloud after being below it within the last 6 bars, and every later close held above the cloud's underside (the pullback held). Ripster's published reclaim is on the 5-12 cloud — this list applies the same reclaim concept to the 34/50, so the 34/50 variant is [ASSUMED], not his published rule.",
    ruleTag: "CONCEPT CONFIRMED · 34/50 VARIANT ASSUMED" },
  { key: "mtf", name: "MTF Setups", streamCount: "85",
    rule: "Price above the 1H 34/50 and daily 20/21 + 50/55 MTF clouds, or a fresh MTF breakout (cross over the 1H cloud) / MTF bounce (wick to the 1H cloud, close back above) in the last 6 bars. Confirmed: Ripster Education, MTF Clouds guide. [ASSUMED: the 6-bar window and 0.2% bounce tolerance are not published.]",
    ruleTag: "CONFIRMED — RIPSTER EDUCATION" },
  { key: "tenAm", name: "10 AM Setups", streamCount: "271–373",
    rule: "After 10:00 ET, a 10m close beyond the 9:30–10:00 opening-range high (long) or low (short) with price still beyond it — the 10:00–10:30 trend-vs-chop decision window. Confirmed concept: Ripster Education, 10 AM Trend Time.",
    ruleTag: "CONFIRMED — RIPSTER EDUCATION" },
];

const GAPS = [
  "[TRUNCATED] The CLOUD HIGHS rule on screen ends mid-sentence ('Sorted by pace RVOL 1.5x and a…'). The remainder is unknown; the replica implements only the legible part and does not filter at 1.5x RVOL.",
  "[NOT PUBLISHED] Ripster's exact LONG GO grading formula (A+/B+/B/C). The grade shown is a transparent proxy — tap any row to see the factors and score that produced it.",
  "[FLOW NOT AVAILABLE] Options-flow premium, call/put ratio and volume-vs-OI need a live options-flow feed. No free feed exists, so the FLOW column shows no numbers rather than invented ones. (Tenet Trade Group's own scanner advertises stock & option flow — that feed is paid/proprietary.)",
  "[ASSUMED] 1R = one daily ATR(14) for magnet distances and scale-out targets. Ripster's R is defined by the trade's stop distance; his exact scanner convention is not published.",
  "[ASSUMED] 'Pressing the RTH high' = within 1% of today's regular-session high, or at/above it.",
  "[ASSUMED] 'BULL CORD n/3' read as the count of MTF clouds price sits above, out of 1H 34/50, daily 20/21, daily 50/55.",
  "[DEVIATION] RVOL pace here = today's cumulative volume ÷ average cumulative volume at the same ET time over the prior 4 sessions in the fetched window. The 20-day same-time average needs paid intraday history. RVOL is also cumulated from 10m bars here vs 5m bars in the artifact replica — measured delta ≤0.03x at the Dec 2 cutoff, no verdict changes.",
  "[UNIVERSE] Counts will differ from the stream: the stream scans Ripster's full universe (unknown, hundreds of names — his 10 AM list showed 271–373). This replica scans the editable starter watchlist below.",
  "[DELAY] Schwab is the live feed when signed in. The Yahoo fallback is ~15 minutes delayed and 10m bars are aggregated from Yahoo's 5m bars (Yahoo offers no native 10m interval). The stream is live. Expect small price/timing differences — the validation panel measures them.",
  "[FEED] Schwab access needs a fresh Schwab login every 7 days (hard token clock). If the feed reports re-auth needed, the scanner cannot scan live until the Schwab login is refreshed — the app says so instead of showing stale rows.",
  "[PROPRIETARY] TENET // RIPSTER 'DEIN v3' internals are not public. This replica copies only the observable layout/logic and Ripster's published education — no TENET code, branding, or data.",
];

// Pre-run Dec 2 backtest (measured on this VM, 2026-12-02, Yahoo history;
// see PRE_RUN note in index.html). The live "Run Dec 2 backtest" button
// re-runs it against whichever feed is live.
// Pre-run Dec 2 backtest — MEASURED on the build VM 2026-12-02 17:20 ET from
// Yahoo Finance history (server-side fetch). Dated record, not a live claim.
// The in-app "Run Dec 2 backtest" button re-runs it against the live feed.
const PRE_RUN_BACKTEST = {"ranAtET": "Wed, Dec 2, 5:26:24 PM ET", "asOfET": "Wed, Dec 2, 2026 \u2014 replica state as of the 1:00\u20131:10 PM ET bar close", "rows": [{"ticker": "BE", "streamPrice": 229.8, "streamGapPct": 0.31, "streamGrade": "C", "streamState": "", "replicaPrice": 228.29, "priceDiffPct": -0.66, "replicaInCloudHighs": true, "replicaGrade": "B", "verdict": "MATCH", "reasons": ["Replica price $228.29 vs stream $229.8 (-0.66%) \u2014 within 1.5% (Yahoo is ~15-min delayed and the stream price is a live print).", "Replica: price was above every cloud at 1:10 PM ET.", "Replica: also pressing the RTH high \u2192 replica flags it as Cloud Highs.", "Grades differ (proxy B vs stream C) \u2014 expected: Ripster's grading formula is [NOT PUBLISHED]; the proxy is transparent, not his."]}, {"ticker": "DOCU", "streamPrice": 89.14, "streamGapPct": 2.99, "streamGrade": "B", "streamState": "", "replicaPrice": 80.17, "priceDiffPct": -10.06, "replicaInCloudHighs": true, "replicaGrade": "A+", "verdict": "MATCH", "reasons": ["Replica price $80.17 vs stream $89.14 (-10.06%) \u2014 far beyond any feed delay (a 10% gap is not a delayed print). The broadcast row for DOCU was very likely misread \u2014 e.g. its Dec 2 day high on Yahoo is nowhere near the snapshot price \u2014 so it is flagged for re-observation like the >25% rows; the replica does not adjust its data to fit.", "Replica: price was above every cloud at 1:10 PM ET.", "Replica: also pressing the RTH high \u2192 replica flags it as Cloud Highs.", "Grades differ (proxy A+ vs stream B) \u2014 expected: Ripster's grading formula is [NOT PUBLISHED]; the proxy is transparent, not his."]}, {"ticker": "CRMD", "streamPrice": 233.85, "streamGapPct": 0.38, "streamGrade": "A+", "streamState": "BULL CORD 3/3", "replicaPrice": 5.53, "priceDiffPct": -97.64, "replicaInCloudHighs": false, "replicaGrade": "C", "verdict": "MISMATCH", "reasons": ["Replica price $5.53 vs stream $233.85 (-97.64%) \u2014 far beyond any feed delay. Yahoo's Dec 2 trading price for CRMD is nowhere near the snapshot figure, so the price observed on the broadcast for this row was very likely misread or belongs to a different symbol. Flagged for re-observation against the stream; the replica does not adjust its data to fit.", "Replica: price was NOT above every cloud at 1:10 PM ET.", "Replica: not within 1% of the RTH high at 1:10 PM ET [ASSUMED pressing threshold] \u2192 replica does not flag it.", "Grades differ (proxy C vs stream A+) \u2014 expected: Ripster's grading formula is [NOT PUBLISHED]; the proxy is transparent, not his."]}, {"ticker": "VRTX", "streamPrice": 53.59, "streamGapPct": 2.51, "streamGrade": "B+", "streamState": "", "replicaPrice": 533.09, "priceDiffPct": 894.76, "replicaInCloudHighs": false, "replicaGrade": "C", "verdict": "MISMATCH", "reasons": ["Replica price $533.09 vs stream $53.59 (894.76%) \u2014 far beyond any feed delay. Yahoo's Dec 2 trading price for VRTX is nowhere near the snapshot figure, so the price observed on the broadcast for this row was very likely misread or belongs to a different symbol. Flagged for re-observation against the stream; the replica does not adjust its data to fit.", "Replica: price was NOT above every cloud at 1:10 PM ET.", "Replica: not within 1% of the RTH high at 1:10 PM ET [ASSUMED pressing threshold] \u2192 replica does not flag it.", "Grades differ (proxy C vs stream B+) \u2014 expected: Ripster's grading formula is [NOT PUBLISHED]; the proxy is transparent, not his."]}, {"ticker": "TSLA", "streamPrice": 425.83, "streamGapPct": 0.11, "streamGrade": "C", "streamState": "", "replicaPrice": 425.53, "priceDiffPct": -0.07, "replicaInCloudHighs": true, "replicaGrade": "B+", "verdict": "MATCH", "reasons": ["Replica price $425.53 vs stream $425.83 (-0.07%) \u2014 within 1.5% (Yahoo is ~15-min delayed and the stream price is a live print).", "Replica: price was above every cloud at 1:10 PM ET.", "Replica: also pressing the RTH high \u2192 replica flags it as Cloud Highs.", "Grades differ (proxy B+ vs stream C) \u2014 expected: Ripster's grading formula is [NOT PUBLISHED]; the proxy is transparent, not his."]}, {"ticker": "ZS", "streamPrice": 259.48, "streamGapPct": 0.61, "streamGrade": "B+", "streamState": "", "replicaPrice": 258.81, "priceDiffPct": -0.26, "replicaInCloudHighs": true, "replicaGrade": "B+", "verdict": "MATCH", "reasons": ["Replica price $258.81 vs stream $259.48 (-0.26%) \u2014 within 1.5% (Yahoo is ~15-min delayed and the stream price is a live print).", "Replica: price was above every cloud at 1:10 PM ET.", "Replica: also pressing the RTH high \u2192 replica flags it as Cloud Highs.", "Proxy grade B+ happens to match the stream grade."]}], "matchCount": 4, "totalCount": 6, "note": "A MATCH means the replica's published-logic rules also flagged the ticker as Cloud Highs on Dec 2 data. It does not mean the replica equals TENET: the on-screen rule was truncated, the grade formula is unpublished, and the stream's universe is larger than this starter watchlist."};

function loadWatchlist() {
  try {
    const raw = JSON.parse(localStorage.getItem(LS_WATCHLIST) || "null");
    if (Array.isArray(raw) && raw.length && raw.every((x) => x.ticker)) return raw;
  } catch { /* fall through to starter */ }
  return CFG.STARTER.map((x) => ({ ...x }));
}
function saveWatchlist(list) {
  try { localStorage.setItem(LS_WATCHLIST, JSON.stringify(list)); } catch { /* private mode */ }
}
function loadLog() {
  try {
    const raw = JSON.parse(localStorage.getItem(LS_LOG) || "null");
    if (Array.isArray(raw)) return raw;
  } catch { /* ignore */ }
  return [];
}
function saveLog(entries) {
  try { localStorage.setItem(LS_LOG, JSON.stringify(entries.slice(0, 50))); } catch { /* ignore */ }
}
let watchlist = loadWatchlist();
let validationLog = loadLog();

// ---------------------------------------------------------------------------
// Auth gate (same shape as TradeDesk's AuthGate)
// ---------------------------------------------------------------------------
const root = document.getElementById("app");

// App state. (Fix 2026-12-02: this object was missing entirely — `state` was
// referenced throughout app.js but never declared, so boot threw a
// ReferenceError inside refreshSession() and render() never ran.)
const state = {
  session: null,
  invite: null,
  inviteState: "checking",
  scanning: false,
  scan: null,
  scanError: null,
  feed: "none",
  feedLabel: "No live feed",
  feedError: null,
  activeList: "cloudHighs",
  themeFilter: "ALL",
  tickerFilter: "",
  comfortable: false,
  expanded: null,
  snapshot: null,
  snapshotRunning: false,
  snapshotError: null,
  lastCompare: null,
  bootError: null,
};

// Race a promise against a timeout so a hung auth call can never freeze the page.
function withTimeout(promise, ms, label) {
  let timer;
  const timeout = new Promise((_, reject) => {
    timer = setTimeout(() => reject(new Error(`${label} timed out after ${ms / 1000}s`)), ms);
  });
  return Promise.race([promise, timeout]).finally(() => clearTimeout(timer));
}

async function checkInvite(session) {
  const email = session?.user?.email?.trim().toLowerCase() ?? "";
  if (!session || !email) return { state: "checking", invite: null };
  const { data, error } = await supabase
    .from("tradedesk_invites").select("role").eq("email", email).maybeSingle();
  if (error) return { state: "error", invite: null };
  if (!data) return { state: "denied", invite: null };
  const role = data.role === "admin" ? "admin" : "member";
  return { state: "allowed", invite: { email, role, isAdmin: role === "admin" } };
}

async function refreshSession() {
  try {
    const { data } = await withTimeout(supabase.auth.getSession(), 10000, "Sign-in check");
    state.session = data.session ?? null;
    if (!state.session) { state.inviteState = "checking"; state.invite = null; return; }
    const r = await withTimeout(Promise.resolve(checkInvite(state.session)), 10000, "Invite check");
    state.inviteState = r.state;
    state.invite = r.invite;
  } catch (e) {
    state.session = state.session ?? null;
    state.inviteState = "error";
    state.invite = null;
    state.bootError = `Sign-in check failed: ${e.message}. Check your connection and tap Try again.`;
  }
}

function esc(s) {
  return String(s ?? "").replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
}
const fmt = (n, d = 2) => (n == null ? "—" : Number(n).toLocaleString("en-US", { minimumFractionDigits: d, maximumFractionDigits: d }));
const fmtPct = (n) => (n == null ? "—" : `${n >= 0 ? "+" : ""}${n.toFixed(2)}%`);

// ---------------------------------------------------------------------------
// Scan orchestration: Schwab first, Yahoo fallback, never stale-as-live.
// ---------------------------------------------------------------------------
function jwt() {
  return state.session?.access_token ?? null;
}

async function runScan() {
  if (!state.session || state.inviteState !== "allowed" || state.scanning) return;
  state.scanning = true;
  state.scanError = null;
  state.feedError = null;
  render();
  const all = [...watchlist, ...CFG.INDEX_TICKERS.map((t) => ({ ticker: t, theme: "INDEX" }))];
  let feed = null;
  let feedError = null;
  // 1. Schwab via the TradeDesk proxy (user JWT).
  try {
    feed = await schwabFeed(jwt(), all);
    const anyOk = feed.results.some((r) => !r.error);
    if (!anyOk) throw new Error("Schwab returned no usable bars for any ticker.");
    state.feed = "schwab";
    state.feedLabel = "Schwab (via TradeDesk proxy) — live";
  } catch (e) {
    feedError = e;
    if (e.code === "SCHWAB_REAUTH") {
      state.feedError = "Schwab login expired (refresh token dies on a hard 7-day clock). Re-auth Schwab, then Refresh — see the banner below.";
    } else {
      state.feedError = `Schwab feed failed: ${e.message}`;
    }
    // 2. Yahoo fallback attempt (browser CORS usually blocks it — reported plainly).
    try {
      feed = await yahooFeed(all);
      const anyOk = feed.results.some((r) => !r.error);
      if (!anyOk) throw new Error("Yahoo returned no usable bars for any ticker.");
      state.feed = "yahoo";
      state.feedLabel = "Yahoo Finance — ~15-min delayed (Schwab unavailable)";
    } catch (ye) {
      feed = null;
      state.feed = "none";
      state.feedLabel = "No live feed";
      state.scanError = `${state.feedError} Yahoo fallback also failed: ${ye.message}. ` +
        "Yahoo's chart API sends no CORS header, so this static site usually cannot read it from the browser. " +
        "The scanner shows nothing rather than stale rows.";
    }
  }
  if (feed) {
    try {
      const scan = await runScanFromFeed(feed, watchlist, CFG.INDEX_TICKERS);
      scan.source = feed.source;
      state.scan = scan;
      if (!scan.ok) state.scanError = scan.error;
    } catch (e) {
      state.scan = null;
      state.scanError = `Scan failed: ${e.message}`;
    }
  }
  state.scanning = false;
  render();
}

function nextBarCloseMs() {
  return Math.ceil(Date.now() / 600000) * 600000;
}

// ---------------------------------------------------------------------------
// Rendering
// ---------------------------------------------------------------------------
function gradeBadge(grade) {
  if (!grade) return '<span class="dim">—</span>';
  const cls = grade === "A+" ? "grade-a" : grade === "B+" ? "grade-bp" : grade === "B" ? "grade-b" : "grade-c";
  return `<span class="grade ${cls}">${esc(grade)}</span>`;
}

function rowDetail(row) {
  const cell = (label, value) => `<div class="cell"><div class="cell-label">${label}</div><div class="cell-value">${value}</div></div>`;
  return `
  <div class="detail">
    <div><p class="detail-h">EMA CLOUDS — last closed 10m bar ${esc(row.lastBarET ?? "")}</p>
      <div class="cells">
        ${cell("10M 5 EMA", fmt(row.ema5))}${cell("10M 12 EMA", fmt(row.ema12))}
        ${cell("10M 8/9", `${fmt(row.ema8)} / ${fmt(row.ema9)}`)}
        ${cell("10M 34 EMA", fmt(row.ema34))}${cell("10M 50 EMA", fmt(row.ema50))}
        ${cell("1H 34/50", `${fmt(row.h1ema34)} / ${fmt(row.h1ema50)}`)}
        ${cell("D 20/21", `${fmt(row.dEma20)} / ${fmt(row.dEma21)}`)}
        ${cell("D 50/55", `${fmt(row.dEma50)} / ${fmt(row.dEma55)}`)}
        ${cell("Daily ATR(14)", fmt(row.atr))}
      </div></div>
    <div><p class="detail-h">STEP · MAGNET · SCALE-OUT</p>
      <div class="cells">
        ${cell("RTH high", fmt(row.rthHigh))}${cell("Premarket high", fmt(row.pmHigh))}
        ${cell("Opening range", `${fmt(row.orLow)} – ${fmt(row.orHigh)}`)}
        ${cell("Next magnet", row.magnetLabel ? `${esc(row.magnetLabel)} $${fmt(row.magnetPrice)}` : "—")}
        ${cell("Magnet distance", row.magnetR != null ? `${row.magnetR}R` : "—")}
        ${cell("Stop (34/50 underside)", fmt(row.stopPrice))}
        ${cell("Scale-out 1R / 2R / 3R", `${fmt(row.target1R)} / ${fmt(row.target2R)} / ${fmt(row.target3R)}`)}
      </div>
      <p class="note-amber">[ASSUMED: 1R = daily ATR(14)] — Ripster's R is set by the trade's own stop; his scanner's exact convention is not published.</p></div>
    <div><p class="detail-h">PROXY GRADE — [NOT PUBLISHED: Ripster's exact grading formula]</p>
      ${row.gradeFactors.length
        ? `<ul class="factors">${row.gradeFactors.map((f) => `<li>${esc(f)}</li>`).join("")}</ul>`
        : `<p class="dim">No proxy grade — price is not above the 10m 34/50 cloud, so the long grading does not apply.</p>`}</div>
    <p class="dim small">RVOL pace = today's cumulative volume ÷ average cumulative volume at the same ET time, prior 4 sessions [DEVIATION from a 20-day average — see Open gaps]. Cumulated from 10m bars here vs 5m bars in the artifact replica (measured delta ≤0.03x).</p>
  </div>`;
}

function visibleRows() {
  const rows = state.scan?.rows ?? [];
  const inList = rows.filter((r) => r.ok && r.lists[state.activeList]);
  const filtered = inList.filter(
    (r) => (state.themeFilter === "ALL" || r.theme === state.themeFilter) &&
      (state.tickerFilter.trim() === "" || r.ticker.includes(state.tickerFilter.trim().toUpperCase())),
  );
  const byRvol = (a, b) => (b.rvolPace ?? 0) - (a.rvolPace ?? 0);
  const byGap = (a, b) => Math.abs(b.gapPct ?? 0) - Math.abs(a.gapPct ?? 0);
  return [...filtered].sort(state.activeList === "gapDownFade" ? byGap : byRvol);
}

function renderGate(inner, note) {
  root.innerHTML = `
    <div class="gate"><div class="gate-card">
      <div class="brand">CloudScanner</div>
      <p class="gate-sub">Ripster cloud scanner replica — login-gated, like TradeDesk.</p>
      ${inner}
      ${note ? `<p class="status" role="status">${esc(note)}</p>` : ""}
      <p class="footnote">Research and education only — not financial advice.</p>
    </div></div>`;
  bindGate();
}

let gateStatus = "";
function bindGate() {
  const g = document.getElementById("googleBtn");
  if (g) g.onclick = async () => {
    gateStatus = "Redirecting to Google…"; render();
    const { error } = await supabase.auth.signInWithOAuth({
      provider: "google",
      options: { redirectTo: window.location.origin + window.location.pathname },
    });
    if (error) { gateStatus = error.message; render(); }
  };
  const f = document.getElementById("magicForm");
  if (f) f.onsubmit = async (e) => {
    e.preventDefault();
    const email = document.getElementById("magicEmail").value.trim();
    if (!email) { gateStatus = "Enter an email address first."; render(); return; }
    gateStatus = "Sending sign-in link…"; render();
    const { error } = await supabase.auth.signInWithOtp({
      email,
      options: { emailRedirectTo: window.location.origin + window.location.pathname },
    });
    gateStatus = error ? error.message : "Check your inbox for the sign-in link. It expires in 1 hour.";
    render();
  };
  const s = document.getElementById("signOutBtn");
  if (s) s.onclick = async () => { await supabase.auth.signOut(); state.session = null; state.invite = null; state.inviteState = "checking"; state.scan = null; render(); };
  const r = document.getElementById("retryBtn");
  if (r) r.onclick = async () => { await refreshSession(); render(); if (state.inviteState === "allowed") runScan(); };
}

function render() {
  if (!state.session) {
    renderGate(`
      <button class="btn btn-primary" id="googleBtn">Continue with Google</button>
      <div class="divider"><span>or</span></div>
      <form id="magicForm" class="magic-form">
        <input type="email" inputMode="email" autocomplete="email" placeholder="you@example.com" id="magicEmail" aria-label="Email address" />
        <button class="btn btn-secondary" type="submit">Email me a sign-in link</button>
      </form>`, gateStatus || state.bootError || "");
    return;
  }
  if (state.inviteState === "checking") {
    renderGate(`<p class="muted">Checking your invite…</p>`, "");
    return;
  }
  if (state.inviteState === "denied") {
    renderGate(`
      <p class="gate-sub">Access not granted</p>
      <p class="muted" style="text-align:left">You're signed in, but this email doesn't have access to this app. If you were given access, contact the person who shared the link with you, then sign in again.</p>
      <button class="btn btn-secondary" id="signOutBtn">Sign out</button>`, "");
    return;
  }
  if (state.inviteState === "error") {
    renderGate(`
      <p class="gate-sub">Couldn't check your access</p>
      <p class="muted" style="text-align:left">Something went wrong checking access. Check your connection and try again.</p>
      <button class="btn btn-primary" id="retryBtn">Try again</button>
      <button class="btn btn-secondary" id="signOutBtn">Sign out</button>`, "");
    return;
  }
  renderApp();
}

function renderApp() {
  const scan = state.scan;
  const rows = scan?.rows ?? [];
  const themes = ["ALL", ...[...new Set(rows.map((r) => r.theme))].sort()];
  const vis = visibleRows();
  const meta = LISTS.find((l) => l.key === state.activeList) ?? LISTS[0];
  const counts = scan?.counts;
  const pad = state.comfortable ? "py-3" : "py-1.5";
  const overall = validationLog.length
    ? (validationLog.reduce((a, e) => a + e.matched, 0) / Math.max(1, validationLog.reduce((a, e) => a + e.total, 0)) * 100).toFixed(1)
    : null;

  root.innerHTML = `
  <div class="page">
    <header class="topbar"><div class="wrap">
      <div class="top-row">
        <div><p class="title">CloudScanner</p>
          <p class="subtitle">Based on Ripster's published EMA Cloud system — not TENET, not affiliated</p></div>
        <div class="indexes">
          ${(scan?.indexes ?? []).map((ix) => `<span class="index-chip"><b>${esc(ix.ticker)}</b> ${fmt(ix.price)} <span class="${ix.changePct >= 0 ? "up" : "down"}">${fmtPct(ix.changePct)}</span></span>`).join("")}
        </div>
        <div class="top-actions">
          <span class="clock dim" id="clockEl"></span>
          <span class="chip">NEXT SCAN <b class="accent" id="countdownEl">--:--</b></span>
          <button class="btn-sm" id="refreshBtn">Refresh</button>
          <button class="btn-sm" id="densityBtn">${state.comfortable ? "Comfortable" : "Compact"}</button>
          <button class="btn-sm" id="signOutBtn2">Sign out</button>
        </div>
      </div>
      <p class="feedline">Feed: <b>${esc(state.feedLabel)}</b> · Last updated: ${scan ? esc(scan.updatedAtET) : "—"}${state.scanning ? " · scanning…" : ""} · Signed in as ${esc(state.invite?.email ?? "")}</p>
      ${state.feedError ? `<p class="feed-warn">${esc(state.feedError)} ${state.feed === "yahoo" ? "" : `To restore Schwab: <a href="${esc(CFG.SCHWAB_AUTH_START_URL)}" target="_blank" rel="noreferrer">sign in to Schwab again</a> in a browser (same re-auth as TradeDesk — the refresh token dies on a hard 7-day clock), then Refresh.`}</p>` : ""}
    </div></header>

    <main class="wrap">
      ${scan ? `<div class="banner banner-${scan.banner.mode.toLowerCase()}"><span class="banner-mode">${scan.banner.mode}</span><span class="dim">${esc(scan.banner.reason)}</span></div>` : ""}
      ${state.scanning && !scan ? `<p class="center dim">Running the first scan — fetching bars for the whole watchlist…</p>` : ""}
      ${state.scanError ? `<div class="error-box"><p><b>No live scan.</b></p><p>${esc(state.scanError)}</p><button class="btn-sm" id="retryScanBtn">Retry scan</button></div>` : ""}
      ${scan && scan.failures.length ? `<p class="warn small">Failed tickers (excluded, not faked): ${esc(scan.failures.join(" · "))}</p>` : ""}

      <div class="layout">
        <nav aria-label="Scanner lists" class="rail">
          ${LISTS.map((l) => `<button type="button" data-list="${l.key}" aria-pressed="${state.activeList === l.key}" class="rail-btn ${state.activeList === l.key ? "active" : ""}">
            <span class="rail-name">${l.name}</span>
            <span class="rail-count">replica ${counts ? counts[l.key] : "—"} · stream Dec 2: ${l.streamCount}</span>
          </button>`).join("")}
        </nav>

        <section class="main-col">
          <div class="panel">
            <p class="panel-title">${meta.name} <span class="tag">${esc(meta.ruleTag)}</span></p>
            <p class="dim small">${esc(meta.rule)}</p>
            <div class="filters">
              <input aria-label="Filter by ticker" placeholder="Filter ticker…" id="tickerFilter" value="${esc(state.tickerFilter)}" />
              <select aria-label="Filter by theme" id="themeFilter">
                ${themes.map((t) => `<option value="${esc(t)}" ${state.themeFilter === t ? "selected" : ""}>${t === "ALL" ? "All themes" : esc(t)}</option>`).join("")}
              </select>
            </div>
          </div>

          <div class="panel table-wrap">
            <table><thead><tr>
              <th>TICKER</th><th>PRICE / GAP</th><th>10M STATE</th>
              <th class="hide-sm">FROM SETUP</th><th class="hide-sm">FLOW</th><th>RVOL</th><th>NEXT MAGNET</th>
            </tr></thead><tbody>
            ${vis.map((row) => `
              <tr class="row" data-ticker="${esc(row.ticker)}">
                <td class="${pad}"><span class="ticker">${esc(row.ticker)}</span><span class="theme">${esc(row.theme)}</span></td>
                <td class="${pad} mono">$${fmt(row.price)}<span class="block ${row.changePct >= 0 ? "up" : "down"}">${fmtPct(row.changePct)}</span></td>
                <td class="${pad}">${gradeBadge(row.grade)} <span class="dim small">${esc(row.stateText)}</span></td>
                <td class="hide-sm ${pad} dim">${esc(row.triggers[state.activeList] ?? "—")}</td>
                <td class="hide-sm ${pad} mono amber small">[FLOW NOT AVAILABLE]</td>
                <td class="${pad} mono">${row.rvolPace != null ? `${row.rvolPace}x` : "—"}</td>
                <td class="${pad} mono">${row.magnetLabel && row.magnetPrice != null ? `${esc(row.magnetLabel)} $${fmt(row.magnetPrice)}<span class="block dim small">${row.magnetR != null ? `${row.magnetR}R` : ""}</span>` : "—"}</td>
              </tr>
              ${state.expanded === row.ticker ? `<tr class="detail-row"><td colspan="7">${rowDetail(row)}</td></tr>` : ""}`).join("")}
            ${scan && vis.length === 0 ? `<tr><td colspan="7" class="center dim pad">No watchlist tickers currently meet the ${esc(meta.name)} rule. That is a real result of the published logic on delayed data — not an error.</td></tr>` : ""}
            </tbody></table>
          </div>
          <p class="dim small">Tap any row for its EMA cloud values, step, magnet and scale-out. Grades are a transparent proxy — Ripster's exact grading formula is [NOT PUBLISHED]. FLOW shows [FLOW NOT AVAILABLE — no free live options-flow feed] instead of invented numbers.</p>

          ${validationPanelHtml(overall)}
          ${watchlistHtml()}
        </section>
      </div>

      <section class="panel gaps">
        <h2>Open gaps — what this replica cannot claim</h2>
        <ul>${GAPS.map((g) => `<li>${esc(g)}</li>`).join("")}</ul>
        <p class="dim small">Sources: Ripster Education — <a href="https://ripstereducation.com/ripster-clouds/ema-clouds/" target="_blank" rel="noreferrer">EMA Clouds guide</a>, <a href="https://ripstereducation.com/ripster-clouds/mtf-clouds/" target="_blank" rel="noreferrer">MTF Clouds guide</a>; stream observation: @ripster47 "Ripster Cloud Scanner Stream", Dec 2, 2026 (X broadcast). Education only — not financial advice.</p>
      </section>
    </main>
  </div>`;
  bindApp();
}

function validationPanelHtml(overall) {
  const snap = state.snapshot;
  return `
  <section class="panel" id="validation">
    <h2>Validation vs actual stream</h2>
    <p class="dim small">No accuracy is claimed in advance — it is measured here. The match rate below is computed from the comparisons actually run, and every mismatch keeps its reasons.</p>
    <div class="sub">
      <p><b>(a) Dec 2, 2026 snapshot — the stream's Cloud Highs rows at 1:12–1:13 PM ET, backtested</b></p>
      <button class="btn-outline" id="backtestBtn" ${state.snapshotRunning ? "disabled" : ""}>${state.snapshotRunning ? "Running backtest…" : "Run Dec 2 backtest"}</button>
      ${state.snapshotError ? `<p class="error-text">${esc(state.snapshotError)}</p>` : ""}
      ${snap ? `
        <p class="mono">Match: <b class="accent">${snap.matchCount}/${snap.totalCount}</b> <span class="dim">(${esc(snap.asOfET)} · ran ${esc(snap.ranAtET)})</span></p>
        ${snap.rows.map((r) => `<div class="snap-row">
          <p class="mono"><b>${esc(r.ticker)}</b> <span class="${r.verdict === "MATCH" ? "up" : r.verdict === "MISMATCH" ? "down" : "amber"}">${r.verdict}</span>
          <span class="dim">stream $${r.streamPrice} (${fmtPct(r.streamGapPct)}, grade ${esc(r.streamGrade)}${r.streamState ? `, ${esc(r.streamState)}` : ""}) · replica ${r.replicaPrice != null ? `$${r.replicaPrice}` : "no data"}${r.replicaGrade ? `, proxy grade ${esc(r.replicaGrade)}` : ""}</span></p>
          <ul class="reasons">${r.reasons.map((x) => `<li>${esc(x)}</li>`).join("")}</ul>
        </div>`).join("")}
        <p class="dim small">${esc(snap.note)}</p>` : `<p class="dim small">No backtest run yet in this session. The Dec 2 backtest needs the live feed (Schwab history or Yahoo history) — run it above once the feed is live.</p>`}
    </div>
    <div class="sub">
      <p><b>(b) Live check — paste the stream's current Cloud Highs tickers</b></p>
      <p class="dim small">While the stream is live, type or paste the tickers it shows (e.g. "BE DOCU CRMD …"). The replica compares them against its own current Cloud Highs list and stores the result.</p>
      <textarea id="pasteBox" rows="3" placeholder="BE DOCU CRMD VRTX TSLA ZS …" aria-label="Tickers currently shown on the actual stream"></textarea>
      <p class="error-text" id="pasteError"></p>
      <button class="btn-outline" id="compareBtn">Compare against replica now</button>
      ${state.lastCompare ? `<div class="mono small">
        <p>Match rate: <b class="accent">${state.lastCompare.matchRate}%</b> <span class="dim">(${esc(state.lastCompare.createdAtET)})</span></p>
        <p>Matched: ${esc(state.lastCompare.matched.join(", ") || "none")}</p>
        <p class="down">Only on stream: ${esc(state.lastCompare.onlyStream.join(", ") || "none")}</p>
        <p class="amber">Only in replica: ${esc(state.lastCompare.onlyReplica.join(", ") || "none")}</p>
      </div>` : ""}
      ${validationLog.length ? `<div class="sub">
        <p class="mono small">Overall live match rate: <b>${overall}%</b> <span class="dim">across ${validationLog.length} stored comparison(s)</span></p>
        <ul class="small dim">${validationLog.slice(0, 10).map((e) => `<li>${esc(e.createdAtET)} — ${e.matchRate}% (${e.matched}/${e.total}) · stream-only: ${esc(e.onlyStream.join(", ") || "none")} · replica-only: ${esc(e.onlyReplica.join(", ") || "none")}</li>`).join("")}</ul>
      </div>` : ""}
    </div>
  </section>`;
}

function watchlistHtml() {
  return `
  <section class="panel">
    <h2>Universe — starter watchlist (editable)</h2>
    <p class="dim small">A curated starter list of liquid large/mid caps in the stream's themes, including every Dec 2 snapshot ticker. It is NOT Ripster's full universe — that list is unknown, which is one reason the replica's counts run below the stream's. SPY / QQQ / IWM are always scanned for the top bar and are not listed here. Saved on this device only (localStorage).</p>
    <div class="chips">${watchlist.map((t) => `<span class="chip-item mono">${esc(t.ticker)} <span class="dim small">${esc(t.theme)}</span> <button type="button" data-remove="${esc(t.ticker)}" aria-label="Remove ${esc(t.ticker)}">×</button></span>`).join("")}</div>
    <form id="addForm" class="add-form">
      <label class="dim small">Ticker<input id="addTicker" placeholder="e.g. SOFI" aria-label="New ticker symbol" /></label>
      <label class="dim small">Theme<input id="addTheme" placeholder="e.g. HOTTIES" aria-label="Theme for new ticker" /></label>
      <button class="btn-outline" type="submit">Add ticker</button>
    </form>
    <p class="error-text" id="addError"></p>
  </section>`;
}

// ---------------------------------------------------------------------------
// Event binding + validation actions
// ---------------------------------------------------------------------------
function bindApp() {
  const q = (s) => document.querySelector(s);
  const refreshBtn = q("#refreshBtn");
  if (refreshBtn) refreshBtn.onclick = () => runScan();
  const retry = q("#retryScanBtn");
  if (retry) retry.onclick = () => runScan();
  const density = q("#densityBtn");
  if (density) density.onclick = () => { state.comfortable = !state.comfortable; render(); };
  const signOut2 = q("#signOutBtn2");
  if (signOut2) signOut2.onclick = async () => {
    await supabase.auth.signOut();
    state.session = null; state.invite = null; state.inviteState = "checking"; state.scan = null; render();
  };
  document.querySelectorAll("[data-list]").forEach((b) => {
    b.onclick = () => { state.activeList = b.dataset.list; state.expanded = null; render(); };
  });
  const tf = q("#tickerFilter");
  if (tf) tf.oninput = (e) => { state.tickerFilter = e.target.value; renderTableOnly(); };
  const th = q("#themeFilter");
  if (th) th.onchange = (e) => { state.themeFilter = e.target.value; render(); };
  document.querySelectorAll("tr.row").forEach((tr) => {
    tr.onclick = () => {
      state.expanded = state.expanded === tr.dataset.ticker ? null : tr.dataset.ticker;
      render();
    };
  });
  document.querySelectorAll("[data-remove]").forEach((b) => {
    b.onclick = (e) => {
      e.stopPropagation();
      watchlist = watchlist.filter((t) => t.ticker !== b.dataset.remove);
      saveWatchlist(watchlist);
      render();
      runScan();
    };
  });
  const addForm = q("#addForm");
  if (addForm) addForm.onsubmit = (e) => {
    e.preventDefault();
    const t = q("#addTicker").value.trim().toUpperCase();
    const theme = q("#addTheme").value.trim().toUpperCase() || "WATCH";
    if (!t) { q("#addError").textContent = "Enter a ticker symbol first."; return; }
    if (!/^[A-Z0-9.$^/]{1,6}$/.test(t)) { q("#addError").textContent = "That doesn't look like a ticker symbol."; return; }
    if (watchlist.some((x) => x.ticker === t)) { q("#addError").textContent = `${t} is already in the watchlist.`; return; }
    watchlist = [...watchlist, { ticker: t, theme }];
    saveWatchlist(watchlist);
    render();
    runScan();
  };
  const backtestBtn = q("#backtestBtn");
  if (backtestBtn) backtestBtn.onclick = () => runBacktest();
  const compareBtn = q("#compareBtn");
  if (compareBtn) compareBtn.onclick = () => runCompare();
}

// Re-render only the table section on ticker-filter typing (keeps focus).
function renderTableOnly() {
  // Simplest correct approach on a static page: full re-render would lose
  // input focus, so update the visible rows in place instead.
  const vis = visibleRows();
  const meta = LISTS.find((l) => l.key === state.activeList) ?? LISTS[0];
  const tbody = document.querySelector("tbody");
  if (!tbody) return;
  const pad = state.comfortable ? "py-3" : "py-1.5";
  tbody.innerHTML = vis.map((row) => `
    <tr class="row" data-ticker="${esc(row.ticker)}">
      <td class="${pad}"><span class="ticker">${esc(row.ticker)}</span><span class="theme">${esc(row.theme)}</span></td>
      <td class="${pad} mono">$${fmt(row.price)}<span class="block ${row.changePct >= 0 ? "up" : "down"}">${fmtPct(row.changePct)}</span></td>
      <td class="${pad}">${gradeBadge(row.grade)} <span class="dim small">${esc(row.stateText)}</span></td>
      <td class="hide-sm ${pad} dim">${esc(row.triggers[state.activeList] ?? "—")}</td>
      <td class="hide-sm ${pad} mono amber small">[FLOW NOT AVAILABLE]</td>
      <td class="${pad} mono">${row.rvolPace != null ? `${row.rvolPace}x` : "—"}</td>
      <td class="${pad} mono">${row.magnetLabel && row.magnetPrice != null ? `${esc(row.magnetLabel)} $${fmt(row.magnetPrice)}<span class="block dim small">${row.magnetR != null ? `${row.magnetR}R` : ""}</span>` : "—"}</td>
    </tr>`).join("") +
    (state.scan && vis.length === 0 ? `<tr><td colspan="7" class="center dim pad">No watchlist tickers currently meet the ${esc(meta.name)} rule. That is a real result of the published logic on delayed data — not an error.</td></tr>` : "");
  tbody.querySelectorAll("tr.row").forEach((tr) => {
    tr.onclick = () => {
      state.expanded = state.expanded === tr.dataset.ticker ? null : tr.dataset.ticker;
      render();
    };
  });
}

async function feedForBacktest() {
  // Returns (ticker, cutoff) => { bars10, bars1h, daily } using the live feed.
  const cutoff = Math.floor(Date.UTC(2026, 11, 2, 18, 13) / 1000);
  const endMs = (cutoff + 86400) * 1000;
  if (state.feed === "schwab") {
    return async (ticker) => {
      // Schwab history per ticker, per-interval windows (same windows the
      // replica's backtest used — daily from Nov 1 2025 so EMA-20/21/50/55
      // and ATR(14) seed; a single Nov 25 window would leave them null).
      const feed = await schwabFeed(jwt(), [{ ticker, theme: "" }], {
        windows: {
          "10m": { startMs: Date.UTC(2026, 10, 25), endMs },
          "30m": { startMs: Date.UTC(2026, 9, 1), endMs },
          daily: { startMs: Date.UTC(2025, 10, 1), endMs },
        },
      });
      const r = feed.results[0];
      if (r.error) throw r.error;
      return { bars10: r.bars10, bars1h: r.bars1h, daily: r.daily };
    };
  }
  // Yahoo fallback: per-interval windows, same as the replica's backtest
  // (5m from Nov 25, 60m from Oct 1, daily from Nov 1 2025 — the 60m/daily
  // windows must be long enough to seed EMA-50).
  return async (ticker) => {
    const { yahooFeed } = await import("./scanner.js");
    const feed = await yahooFeed([{ ticker, theme: "" }], {
      periods: {
        "5m": { p1: Math.floor(Date.UTC(2026, 10, 25) / 1000), p2: cutoff + 86400 },
        "60m": { p1: Math.floor(Date.UTC(2026, 9, 1) / 1000), p2: cutoff + 86400 },
        "1d": { p1: Math.floor(Date.UTC(2025, 10, 1) / 1000), p2: cutoff + 86400 },
      },
    });
    const r = feed.results[0];
    if (r.error) throw r.error;
    return { bars10: r.bars10, bars1h: r.bars1h, daily: r.daily };
  };
}

async function runBacktest() {
  if (state.snapshotRunning) return;
  if (state.feed === "none") {
    state.snapshotError = "No live feed — the Dec 2 backtest needs Schwab history or Yahoo history, and neither is reachable right now. " +
      (state.feedError ? state.feedError : "Run a scan first.");
    render();
    return;
  }
  state.snapshotRunning = true;
  state.snapshotError = null;
  render();
  try {
    const fetchTicker = await feedForBacktest();
    state.snapshot = await validateSnapshot(fetchTicker, CFG.STREAM_SNAPSHOT);
  } catch (e) {
    state.snapshotError = `Backtest failed: ${e.message}`;
  }
  state.snapshotRunning = false;
  render();
}

function runCompare() {
  const box = document.querySelector("#pasteBox");
  const err = document.querySelector("#pasteError");
  const text = box?.value ?? "";
  if (!text.trim()) { if (err) err.textContent = "Paste at least one ticker from the stream first."; return; }
  if (!state.scan?.ok) { if (err) err.textContent = "Run a live scan first — there is no replica list to compare against yet."; return; }
  const found = new Set();
  for (const m of text.toUpperCase().matchAll(/\$?([A-Z]{1,6})\b/g)) {
    const t = m[1];
    if (t && !["PM", "AM", "ET", "RTH", "THE", "AND", "FOR", "LONG", "GO", "CLOUD", "HIGHS", "PRICE", "GAP", "STATE", "FLOW", "RVOL", "NEXT", "MAGNET", "SETUP", "FROM", "WATCH", "STREAM", "REPLICA", "LIST", "SCAN", "LIVE"].includes(t)) found.add(t);
  }
  const streamTickers = [...found];
  const replicaTickers = state.scan.rows.filter((r) => r.lists.cloudHighs).map((r) => r.ticker)
    .sort((a, b) => (state.scan.rows.find((x) => x.ticker === b)?.rvolPace ?? 0) - (state.scan.rows.find((x) => x.ticker === a)?.rvolPace ?? 0));
  const matched = streamTickers.filter((t) => replicaTickers.includes(t));
  const onlyStream = streamTickers.filter((t) => !replicaTickers.includes(t));
  const onlyReplica = replicaTickers.filter((t) => !streamTickers.includes(t));
  const denom = Math.max(streamTickers.length, replicaTickers.length);
  const matchRate = denom === 0 ? 0 : r2((matched.length / denom) * 100);
  const entry = {
    id: Date.now(), createdAtET: etClock(Math.floor(Date.now() / 1000)),
    streamTickers, matched: matched.length, total: denom, matchRate, onlyStream, onlyReplica,
  };
  validationLog = [entry, ...validationLog].slice(0, 50);
  saveLog(validationLog);
  state.lastCompare = { ...entry, matched, onlyStream, onlyReplica };
  render();
}

// ---------------------------------------------------------------------------
// Clock + countdown + polling
// ---------------------------------------------------------------------------
function tickClock() {
  const clockEl = document.querySelector("#clockEl");
  if (clockEl) {
    clockEl.textContent = new Intl.DateTimeFormat("en-US", {
      timeZone: "America/New_York", hour: "numeric", minute: "2-digit", second: "2-digit", hour12: true,
    }).format(new Date()) + " ET";
  }
  const cd = document.querySelector("#countdownEl");
  if (cd) {
    const secs = Math.max(0, Math.round((nextBarCloseMs() - Date.now()) / 1000));
    cd.textContent = `${String(Math.floor(secs / 60)).padStart(2, "0")}:${String(secs % 60).padStart(2, "0")}`;
  }
}
setInterval(tickClock, 1000);
setInterval(() => {
  // Rescan on each 10-minute bar close while signed in.
  if (state.session && state.inviteState === "allowed") runScan();
}, 60000);

// ---------------------------------------------------------------------------
// Boot
// ---------------------------------------------------------------------------
(async function boot() {
  render();
  try {
    await refreshSession();
  } catch (e) {
    state.bootError = `CloudScanner failed to start: ${e.message}`;
    state.inviteState = "error";
  }
  render();
  if (state.session && state.inviteState === "allowed") runScan();
  supabase.auth.onAuthStateChange(async (_event, session) => {
    state.session = session ?? null;
    if (!session) { state.invite = null; state.inviteState = "checking"; state.scan = null; render(); return; }
    await refreshSession();
    render();
    if (state.inviteState === "allowed") runScan();
  });
})();
