// RipCloudScanner (live page) — sign-in, Schwab feed orchestration and the desk UI. Static site, no build step.
// Sign-in is the same as TradeDesk and CloudScanner: Supabase Auth (Google or an emailed link) plus the
// same invite list (public.tradedesk_invites). The Schwab proxy key is NEVER in this page: the scan worker
// sends only the signed-in user's Supabase JWT. The scanner rules are the replica's own Python files (./py),
// run in the browser by worker.js, so this page and the RipCloudScanner GitHub job give the same answers.
if (!window.supabase || typeof window.supabase.createClient !== "function") {
  document.getElementById("app").textContent = "RipCloudScanner failed to load: the sign-in library did not load. Check your connection and hard-refresh the page.";
  throw new Error("Supabase library failed to load");
}
const CFG = window.RCS_CONFIG;
const supabase = window.supabase.createClient(CFG.SUPABASE_URL, CFG.SUPABASE_ANON_KEY);
const root = document.getElementById("app");
const LS = { list: "rcs.list.v1", custom: "rcs.custom.v1", tab: "rcs.tab.v1" };
const lsGet = (k, d) => { try { const v = localStorage.getItem(k); return v == null ? d : v; } catch { return d; } };
const lsSet = (k, v) => { try { localStorage.setItem(k, v); } catch { /* private mode */ } };

const TAB_NAMES = {
  gap_go: "Gap & Go", gap_crap: "Gap & Crap", gap_crap_v1: "Gap & Crap (v1)", gap_down_fade: "Gap Down & Fade",
  curls_512: "5/12 Curls", fail_512: "5/12 Fail", fade_512: "5/12 Fade", holds_512: "5/12 Holds",
  reclaim_3450: "34/50 Reclaim", mtf_setups: "MTF Setups", cloud_highs: "Cloud Highs", ten_am: "10 AM Setups",
  mtf_magnets: "MTF Magnets", atr_movers: "ATR Movers", day2: "Day 2 / Day 3", after_hours: "After Hours",
  runner_flow: "Runner Flow", gap_down_reversal: "Gap Down Reversal", prev_day_levels: "Prev Day Levels",
  session_setups: "Session Setups", top_plays: "Top Plays",
};
// Tab-specific columns, in the order the GitHub job's LATEST.md uses.
const EXTRA_COLS = ["event", "event_bar", "setup_code", "setup_name", "stop", "runner", "htf_triggers", "six_cloud",
  "next_cloud", "next_level", "next_atr", "magnet", "magnet_px", "pmh_dist_pct", "from_T_atr", "high_vol", "day_n",
  "day1_chg", "day1_rvol", "run_bars", "level", "level_px", "room", "atr_move", "or_high", "or_low", "reason"];
const BASE_COLS = new Set(["tab", "ticker", "theme", "side", "status", "grade", "cond", "price", "chg_pct", "gap_pct",
  "rvol", "setup", "tradingview"]);
const LABELS = {
  chg_pct: "Chg %", gap_pct: "Gap %", rvol: "RVol", dtr_pct: "Day range % ATR", pmh: "PM high", pml: "PM low",
  cloud_512: "10m 5/12", cloud_3450: "10m 34/50", event_bar: "Bar", setup_code: "Code", setup_name: "Setup",
  htf_triggers: "HTF triggers", six_cloud: "Six clouds", next_cloud: "Next cloud", next_level: "Next level",
  next_atr: "ATRs away", magnet_px: "Magnet price", pmh_dist_pct: "From PMH %", from_T_atr: "From trigger (ATR)",
  from_T_pct: "From trigger %", high_vol: "High vol", day_n: "Day", day1: "Day 1", day1_chg: "Day 1 chg",
  day1_range_atr: "Day 1 range (ATR)", day1_rvol: "Day 1 RVol", run_bars: "Bars riding", level_px: "Level price",
  atr_move: "ATR move", or_high: "OR high", or_low: "OR low", cloud_top: "Cloud top",
};

const state = {
  session: null, inviteState: "checking", bootError: null,
  stage: "", progress: null, scanning: false,
  result: null, live: false, scannedAt: null, failed: [], seconds: 0,
  error: null,
  tab: lsGet(LS.tab, "cloud_highs"), side: "ALL", status: "ALL", query: "", open: null,
  list: lsGet(LS.list, "core"), custom: lsGet(LS.custom, ""), showTickers: false,
  nextScanAt: null,
};

// ---------------------------------------------------------------- helpers
const esc = (s) => String(s ?? "").replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
const ET_TIME = new Intl.DateTimeFormat("en-US", { timeZone: "America/New_York", hour: "numeric", minute: "2-digit" });
const ET_DATE = new Intl.DateTimeFormat("en-US", { timeZone: "America/New_York", weekday: "short", month: "short", day: "numeric" });
const fmtNum = (v, d = 2) => (typeof v === "number" ? v.toLocaleString("en-US", { minimumFractionDigits: d, maximumFractionDigits: d }) : (v ?? ""));
const fmtPct = (v) => (typeof v === "number" ? `${v >= 0 ? "+" : ""}${v.toFixed(2)}%` : "");
const fmtCell = (k, v) => {
  if (v == null || v === "") return "";
  if (typeof v === "boolean") return v ? "yes" : "no";
  if (typeof v === "number") return /pct|chg/.test(k) ? fmtPct(v) : fmtNum(v, k === "rvol" || /atr/.test(k) ? 2 : 2);
  return String(v);
};
const TV_MAP = { "ES=F": "CME:ES1!", "NQ=F": "CME:NQ1!", "^SPX": "SP:SPX", "^VIX": "CBOE:VIX" };
function tvUrl(row) {
  const u = row.tradingview;
  if (typeof u === "string" && u.startsWith("https://www.tradingview.com/chart/?symbol=")) return u;
  const t = String(row.ticker || "").toUpperCase();
  return "https://www.tradingview.com/chart/?symbol=" + encodeURIComponent(TV_MAP[t] || t);
}
// ?asof=2026-12-02T15:18 replays that moment (ET) from the cached 10 days of bars; no auto rescans.
const REPLAY = (() => {
  const v = new URLSearchParams(window.location.search).get("asof");
  if (!v || !/^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}$/.test(v)) return null;
  const probe = new Date(v + ":00Z");
  if (isNaN(probe)) return null;
  // treat the typed time as New York time: find the ET offset for that day
  const parts = new Intl.DateTimeFormat("en-US", { timeZone: "America/New_York", timeZoneName: "shortOffset" }).formatToParts(probe);
  const off = (parts.find((p) => p.type === "timeZoneName")?.value || "GMT-5").replace("GMT", "") || "-5";
  const m = off.match(/^([+-])(\d{1,2})(?::(\d{2}))?$/);
  const iso = m ? `${v}:00${m[1]}${m[2].padStart(2, "0")}:${m[3] || "00"}` : `${v}:00-05:00`;
  return isNaN(new Date(iso)) ? null : iso;
})();
const TICKER_RE = /^[A-Z][A-Z0-9.\-]{0,9}$/;
function customTickers() {
  return [...new Set(state.custom.toUpperCase().split(/[\s,;]+/).filter((t) => TICKER_RE.test(t)))];
}
function tickerList() {
  const base = state.list === "full" ? [...CFG.CORE, ...CFG.EXTRA] : [...CFG.CORE];
  // SPY and QQQ first: the regime banner needs them even if the scan is cut short.
  const all = ["SPY", "QQQ", "IWM", ...base, ...customTickers()];
  return [...new Set(all)];
}
function withTimeout(p, ms, label) {
  let timer;
  return Promise.race([p, new Promise((_, rej) => { timer = setTimeout(() => rej(new Error(`${label} timed out after ${ms / 1000}s`)), ms); })])
    .finally(() => clearTimeout(timer));
}

// ---------------------------------------------------------------- auth (same as CloudScanner / TradeDesk)
async function checkInvite(session) {
  const email = session?.user?.email?.trim().toLowerCase() ?? "";
  if (!email) return "checking";
  const { data, error } = await supabase.from("tradedesk_invites").select("role").eq("email", email).maybeSingle();
  if (error) return "error";
  return data ? "allowed" : "denied";
}
async function refreshSession() {
  try {
    const { data } = await withTimeout(supabase.auth.getSession(), 10000, "Sign-in check");
    state.session = data.session ?? null;
    state.inviteState = state.session ? await withTimeout(checkInvite(state.session), 10000, "Invite check") : "checking";
  } catch (e) {
    state.inviteState = "error";
    state.bootError = `Sign-in check failed: ${e.message}. Check your connection and tap Try again.`;
  }
}
async function freshJwt() {
  const { data } = await supabase.auth.getSession(); // refreshes the access token when it is close to expiry
  state.session = data.session ?? state.session;
  return state.session?.access_token ?? null;
}

// ---------------------------------------------------------------- worker
let worker = null;
function getWorker() {
  if (worker) return worker;
  worker = new Worker("./worker.js?v=1");
  worker.onmessage = (ev) => {
    const m = ev.data || {};
    if (m.type === "stage") { state.stage = m.text; renderStatus(); }
    else if (m.type === "progress") { state.progress = m; renderStatus(); }
    else if (m.type === "result") {
      Object.assign(state, { scanning: false, result: m.data, live: m.live, scannedAt: m.scannedAt, failed: m.failed,
        seconds: m.seconds, error: null, stage: "", progress: null });
      scheduleNext();
      render();
    } else if (m.type === "error") {
      Object.assign(state, { scanning: false, error: { code: m.code, message: m.message }, stage: "", progress: null });
      if (m.code !== "SCHWAB_REAUTH" && m.code !== "AUTH" && m.code !== "FORBIDDEN") scheduleNext();
      render();
    }
  };
  worker.onerror = (e) => {
    Object.assign(state, { scanning: false, error: { code: "ENGINE", message: `The scanner engine stopped: ${e.message || "worker error"}` } });
    render();
  };
  return worker;
}
async function runScan(full = false) {
  if (state.scanning) return;
  const jwt = await freshJwt();
  if (!jwt) { render(); return; }
  clearTimeout(scanTimer);
  state.scanning = true;
  state.error = null;
  state.stage = "Fetching Schwab bars…";
  state.progress = null;
  render();
  getWorker().postMessage({ type: "scan", jwt, tickers: tickerList(), cfg: CFG, full, asof: REPLAY });
}
let scanTimer = null;
function scheduleNext() {
  clearTimeout(scanTimer);
  if (REPLAY || (!state.live && state.result)) { state.nextScanAt = null; return; } // closed or replay: on demand only
  // rescan just after each 10-minute bar closes (the tabs judge the latest closed 10m bar)
  const now = Date.now(), step = 600000;
  let at = Math.ceil(now / step) * step + 45000;
  if (at - now < 60000) at += step;
  state.nextScanAt = at;
  scanTimer = setTimeout(() => {
    if (document.visibilityState === "visible") runScan(); else state.nextScanAt = null;
  }, at - now);
}
document.addEventListener("visibilitychange", () => {
  if (document.visibilityState !== "visible" || state.inviteState !== "allowed" || state.scanning) return;
  if (state.live && state.scannedAt && Date.now() - state.scannedAt > 660000) runScan();
});

// ---------------------------------------------------------------- render: gate
let gateStatus = "";
function renderGate(inner, note) {
  root.innerHTML = `
    <div class="gate"><div class="gate-card">
      <div class="brand">RipCloudScanner</div>
      <p class="gate-sub">Ripster cloud scanner replica, live from Schwab. Same sign-in as TradeDesk.</p>
      ${inner}
      ${note ? `<p class="status" role="status">${esc(note)}</p>` : ""}
      <p class="footnote">Research and education only, not financial advice.</p>
    </div></div>`;
  bindGate();
}
function bindGate() {
  const redirect = window.location.origin + window.location.pathname;
  const g = document.getElementById("googleBtn");
  if (g) g.onclick = async () => {
    gateStatus = "Redirecting to Google…"; render();
    const { error } = await supabase.auth.signInWithOAuth({ provider: "google", options: { redirectTo: redirect } });
    if (error) { gateStatus = error.message; render(); }
  };
  const f = document.getElementById("magicForm");
  if (f) f.onsubmit = async (e) => {
    e.preventDefault();
    const email = document.getElementById("magicEmail").value.trim();
    if (!email) { gateStatus = "Enter an email address first."; render(); return; }
    gateStatus = "Sending sign-in link…"; render();
    const { error } = await supabase.auth.signInWithOtp({ email, options: { emailRedirectTo: redirect } });
    gateStatus = error ? error.message : "Check your inbox for the sign-in link. It expires in 1 hour.";
    render();
  };
  const s = document.getElementById("signOutBtn");
  if (s) s.onclick = signOut;
  const r = document.getElementById("retryBtn");
  if (r) r.onclick = async () => { state.bootError = null; await refreshSession(); render(); if (state.inviteState === "allowed") runScan(); };
}
async function signOut() {
  await supabase.auth.signOut();
  clearTimeout(scanTimer);
  Object.assign(state, { session: null, inviteState: "checking", result: null });
  render();
}

// ---------------------------------------------------------------- render: app
function render() {
  if (!state.session) {
    renderGate(`
      <button class="btn btn-primary" id="googleBtn">Continue with Google</button>
      <div class="divider"><span>or</span></div>
      <form id="magicForm" class="magic-form">
        <input type="email" inputmode="email" autocomplete="email" placeholder="you@example.com" id="magicEmail" aria-label="Email address" />
        <button class="btn btn-secondary" type="submit">Email me a sign-in link</button>
      </form>`, gateStatus || state.bootError || "");
    return;
  }
  if (state.inviteState === "checking") { renderGate(`<p class="muted">Checking your invite…</p>`, ""); return; }
  if (state.inviteState === "denied") {
    renderGate(`<p class="gate-sub">Access not granted</p>
      <p class="muted">You're signed in, but this email isn't on the TradeDesk invite list.</p>
      <button class="btn btn-secondary" id="signOutBtn">Sign out</button>`, "");
    return;
  }
  if (state.inviteState === "error") {
    renderGate(`<p class="gate-sub">Couldn't check your access</p>
      <button class="btn btn-primary" id="retryBtn">Try again</button>
      <button class="btn btn-secondary" id="signOutBtn">Sign out</button>`, state.bootError || "");
    return;
  }
  renderApp();
}

function counts(rows) {
  const go = rows.filter((r) => r.status === "GO").length;
  return { go, all: rows.length };
}
function visibleRows() {
  const rows = state.result?.tabs?.[state.tab] ?? [];
  const q = state.query.trim().toUpperCase();
  const out = rows.filter((r) => (state.side === "ALL" || r.side === state.side)
    && (state.status === "ALL" || r.status === state.status)
    && (!q || String(r.ticker).includes(q) || String(r.theme || "").toUpperCase().includes(q)));
  // GO before WAIT, otherwise the engine's own order (the job's LATEST.md sorts the same way)
  return out.map((r, i) => [r, i]).sort((a, b) => String(a[0].status).localeCompare(String(b[0].status)) || a[1] - b[1]).map((x) => x[0]);
}

function regimeHtml() {
  const reg = state.result?.regime;
  if (!reg) return "";
  const cls = reg.name === "CHOP" ? "banner-chop" : (reg.name === "UNKNOWN" ? "" : "banner-trend");
  const det = Object.entries(reg.detail || {}).map(([k, v]) =>
    `<span class="mono small">${esc(k)} ${fmtNum(v.price)} · ${esc(v.where)} premarket range ${fmtNum(v.pml)}–${fmtNum(v.pmh)}</span>`).join("");
  const tgt = reg.name === "CHOP" ? "Chop day: targets about 50% of ATR" : (reg.name === "UNKNOWN" ? "" : "Trend day: targets about 100% of ATR");
  return `<div class="banner ${cls}"><span class="banner-mode">${esc(reg.name)}</span>${det}<span class="small dim">${esc(tgt)}</span></div>`;
}

function statusHtml() {
  const parts = [];
  if (state.error) {
    const e = state.error;
    let extra = "";
    if (e.code === "SCHWAB_REAUTH") extra = ` <a href="${esc(CFG.SCHWAB_AUTH_START_URL)}" target="_blank" rel="noreferrer">Sign in to Schwab again</a> (same 7-day re-auth as TradeDesk), then tap Rescan.`;
    else if (e.code === "AUTH") extra = " Tap Sign out, then sign in again.";
    parts.push(`<p class="feed-warn" role="alert">${esc(e.message)}${extra}</p>`);
  }
  if (state.scanning) {
    const p = state.progress;
    const pct = p && p.total ? Math.round((100 * p.done) / p.total) : 0;
    const txt = p && p.done < p.total ? `Fetching Schwab bars: ${p.done} of ${p.total}${p.ticker ? ` (${esc(p.ticker)})` : ""}` : esc(state.stage);
    parts.push(`<div class="panel"><p class="small">${txt}</p><div class="progress"><span id="pbar" data-pct="${pct}"></span></div>
      <p class="small dim">The first scan of the day fetches 10 days of 1-minute bars per ticker, paced under Schwab's rate limit. Later scans only fetch new bars.</p></div>`);
  }
  return parts.join("");
}
function renderStatus() {
  const el = document.getElementById("status");
  if (el) { el.innerHTML = statusHtml(); paintBar(); } else render();
}
function paintBar() {
  const b = document.getElementById("pbar");
  if (b) b.style.width = `${b.dataset.pct}%`; // CSSOM write, allowed under style-src 'self'
}

function feedLine() {
  if (!state.result) return "";
  const asof = new Date(state.result.asof);
  const when = REPLAY ? `replay as of ${ET_DATE.format(asof)} at ${ET_TIME.format(asof)} ET` : state.live ? `as of ${ET_TIME.format(asof)} ET` : `market closed, showing ${ET_DATE.format(asof)} at ${ET_TIME.format(asof)} ET`;
  const next = state.nextScanAt ? ` · next rescan ${ET_TIME.format(new Date(state.nextScanAt))} ET` : "";
  const failed = state.failed?.length ? ` · no Schwab data for ${state.failed.length}: ${esc(state.failed.slice(0, 8).join(", "))}${state.failed.length > 8 ? "…" : ""}` : "";
  return `<p class="feedline">Live Schwab bars · ${state.result.tickers} tickers · ${esc(when)}${esc(next)}${failed}</p>`;
}

function railHtml() {
  const order = state.result?.order ?? Object.keys(TAB_NAMES);
  return order.map((k) => {
    const c = counts(state.result?.tabs?.[k] ?? []);
    return `<button class="rail-btn ${k === state.tab ? "active" : ""}" data-tab="${esc(k)}">
      <span class="rail-name">${esc(TAB_NAMES[k] || k)}</span>
      <span class="rail-count">${state.result ? `<span class="go">${c.go} GO</span> · ${c.all}` : "—"}</span></button>`;
  }).join("");
}

function tableHtml() {
  const all = state.result?.tabs?.[state.tab] ?? [];
  const rows = visibleRows();
  const extras = EXTRA_COLS.filter((k) => all.some((r) => r[k] != null && r[k] !== "")).slice(0, 3);
  if (!state.result) return `<div class="panel"><p class="dim small">No scan yet.</p></div>`;
  if (!rows.length) return `<div class="panel"><p class="dim small">${all.length ? "Nothing matches these filters." : "No names in this tab right now."}</p></div>`;
  const head = `<tr><th></th><th>Ticker</th><th>Side</th><th>Status</th><th>Grade</th><th class="num">Price</th><th class="num">Chg %</th>
    <th class="num hide-sm">Gap %</th><th class="num">RVol</th><th class="hide-sm">Setup</th>${extras.map((k) => `<th class="hide-sm">${esc(LABELS[k] || k)}</th>`).join("")}</tr>`;
  const body = rows.map((r) => {
    const key = `${r.ticker}|${r.side}|${r.setup ?? ""}|${r.setup_name ?? ""}|${r.event ?? ""}`;
    const st = r.status === "GO" ? "st-go" : (r.status === "WAIT" ? "st-wait" : "st-other");
    const side = r.side === "LONG" ? "side-long" : (r.side === "SHORT" ? "side-short" : "");
    const open = state.open === key;
    const detail = open ? `<tr class="detail-row"><td colspan="${10 + extras.length}"><div class="kv">${
      Object.entries(r).filter(([k, v]) => k !== "tradingview" && k !== "tab" && v != null && v !== "")
        .map(([k, v]) => `<div><b>${esc(LABELS[k] || k)}</b>${esc(fmtCell(k, v))}</div>`).join("")}</div></td></tr>` : "";
    return `<tr class="row" data-key="${esc(key)}">
      <td><a class="tv-btn" href="${esc(tvUrl(r))}" target="_blank" rel="noopener noreferrer" title="Open ${esc(r.ticker)} in TradingView">Chart ↗</a></td>
      <td><span class="ticker">${esc(r.ticker)}</span><span class="theme">${esc(r.theme || "")}</span></td>
      <td class="${side}">${esc(r.side || "")}</td>
      <td><span class="${st}">${esc(r.status || "")}</span></td>
      <td><span class="mono small">${esc(r.grade || "")}</span><span class="theme">${esc(r.cond || "")}</span></td>
      <td class="num">${esc(fmtNum(r.price))}</td>
      <td class="num ${r.chg_pct >= 0 ? "up" : "down"}">${esc(fmtPct(r.chg_pct))}</td>
      <td class="num hide-sm">${esc(fmtPct(r.gap_pct))}</td>
      <td class="num">${esc(fmtNum(r.rvol))}</td>
      <td class="hide-sm small">${esc(r.setup ?? "")}</td>
      ${extras.map((k) => `<td class="hide-sm small">${esc(fmtCell(k, r[k]))}</td>`).join("")}
    </tr>${detail}`;
  }).join("");
  return `<div class="panel table-wrap"><table><thead>${head}</thead><tbody>${body}</tbody></table></div>`;
}

function tickersPanel() {
  if (!state.showTickers) return "";
  const n = tickerList().length;
  return `<div class="panel"><h2>Tickers to scan</h2>
    <div class="seg" role="group" aria-label="Ticker list">
      <button data-list="core" class="${state.list === "core" ? "on" : ""}">Core (${CFG.CORE.length})</button>
      <button data-list="full" class="${state.list === "full" ? "on" : ""}">Core + stream names (${CFG.CORE.length + CFG.EXTRA.length})</button>
    </div>
    <p class="spec">Add your own tickers, separated by spaces or commas:</p>
    <textarea id="customTickers" class="wl" spellcheck="false" autocapitalize="characters">${esc(state.custom)}</textarea>
    <p class="spec">${n} tickers in total. Each ticker costs 3 Schwab calls on the first scan of the day and 1 call per rescan.</p>
    <button class="btn-outline" id="saveTickers">Save and rescan</button></div>`;
}

function renderApp() {
  const spec = state.result?.specs?.[state.tab] ?? "";
  const name = TAB_NAMES[state.tab] || state.tab;
  root.innerHTML = `
  <div class="page">
    <header class="topbar"><div class="wrap-wide">
      <div class="top-row">
        <div><h1 class="title">RipCloudScanner</h1><p class="subtitle">Ripster cloud scanner replica · live Schwab data</p></div>
        <div class="top-actions">
          <button class="btn-outline" id="rescanBtn" ${state.scanning ? "disabled" : ""}>${state.scanning ? "Scanning…" : "Rescan"}</button>
          <button class="btn-sm" id="tickersBtn">Tickers</button>
          <button class="btn-sm" id="signOutBtn">Sign out</button>
        </div>
      </div>
      ${feedLine()}
    </div></header>
    <main class="wrap-wide">
      ${regimeHtml()}
      <div id="status">${statusHtml()}</div>
      ${tickersPanel()}
      <div class="layout">
        <nav class="rail" aria-label="Scanner tabs">${railHtml()}</nav>
        <section class="main-col">
          <div class="panel">
            <p class="panel-title">${esc(name)}</p>
            ${spec ? `<p class="spec">${esc(spec)}</p>` : ""}
            <div class="filters">
              <div class="seg" role="group" aria-label="Side">${["ALL", "LONG", "SHORT"].map((s) => `<button data-side="${s}" class="${state.side === s ? "on" : ""}">${s === "ALL" ? "Both sides" : s[0] + s.slice(1).toLowerCase()}</button>`).join("")}</div>
              <div class="seg" role="group" aria-label="Status">${["ALL", "GO", "WAIT"].map((s) => `<button data-status="${s}" class="${state.status === s ? "on" : ""}">${s === "ALL" ? "Any status" : s}</button>`).join("")}</div>
              <input id="q" type="search" placeholder="Ticker or theme" value="${esc(state.query)}" aria-label="Filter by ticker or theme" />
            </div>
          </div>
          <div id="table">${tableHtml()}</div>
          <p class="footnote">Tap a row for every field. Chart ↗ opens the ticker in TradingView. The rules are the RipCloudScanner replica's, built from Ripster's stream and his published lessons; tabs marked GUESS or UNTESTED were never shown on stream. Research and education only, not financial advice.</p>
        </section>
      </div>
    </main>
  </div>`;
  paintBar();
  bindApp();
}

function rerenderTable() {
  const t = document.getElementById("table");
  if (t) { t.innerHTML = tableHtml(); bindTable(); }
}
function bindTable() {
  document.querySelectorAll("tr.row").forEach((tr) => {
    tr.onclick = (e) => {
      if (e.target.closest("a")) return; // the Chart button opens TradingView, not the detail row
      state.open = state.open === tr.dataset.key ? null : tr.dataset.key;
      rerenderTable();
    };
  });
}
function bindApp() {
  document.getElementById("rescanBtn").onclick = () => runScan();
  document.getElementById("signOutBtn").onclick = signOut;
  document.getElementById("tickersBtn").onclick = () => { state.showTickers = !state.showTickers; render(); };
  document.querySelectorAll("[data-tab]").forEach((b) => b.onclick = () => { state.tab = b.dataset.tab; state.open = null; lsSet(LS.tab, state.tab); render(); });
  document.querySelectorAll("[data-side]").forEach((b) => b.onclick = () => { state.side = b.dataset.side; render(); });
  document.querySelectorAll("[data-status]").forEach((b) => b.onclick = () => { state.status = b.dataset.status; render(); });
  document.querySelectorAll("[data-list]").forEach((b) => b.onclick = () => { state.list = b.dataset.list; lsSet(LS.list, state.list); render(); });
  const q = document.getElementById("q");
  if (q) q.oninput = () => { state.query = q.value; rerenderTable(); };
  const save = document.getElementById("saveTickers");
  if (save) save.onclick = () => {
    state.custom = document.getElementById("customTickers").value;
    lsSet(LS.custom, state.custom);
    state.showTickers = false;
    runScan();
  };
  bindTable();
}

// ---------------------------------------------------------------- boot
(async function boot() {
  render();
  await refreshSession();
  render();
  if (state.inviteState === "allowed") runScan();
  supabase.auth.onAuthStateChange(async (event, session) => {
    if (event === "TOKEN_REFRESHED" && session && worker) { worker.postMessage({ type: "jwt", jwt: session.access_token }); return; }
    const was = state.inviteState;
    state.session = session ?? null;
    if (!session) { state.inviteState = "checking"; render(); return; }
    if (event === "SIGNED_IN" && was === "allowed") return;
    await refreshSession();
    render();
    if (state.inviteState === "allowed" && !state.result && !state.scanning) runScan();
  });
})();
