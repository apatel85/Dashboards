# AGENTLOG — RipCloudScanner (live page)
> AI agents: read this first. Newest entry at top. Per entry: date · request · change · version · verification.

## Decisions (standing — don't re-litigate)
- The scanner rules live in the private repo `apatel85/RipCloudScanner` (`replica/*.py`). `py/` here is a COPY of
  `data.py scanner.py tabs.py universe.py tv.py web_entry.py`. Change the rules there, then copy the files here and
  bump `PY_VER` in `worker.js`. Never fork the logic into JS: one engine keeps the page and the GitHub job identical.
- The Python runs in the browser with Pyodide 0.26.4, vendored under `vendor/pyodide/` (numpy, pandas, dateutil,
  pytz, six, tzdata wheels only). No CDN at runtime. About 50 MB on the first visit, cached by the browser afterwards.
- Same Supabase project, invite list (`public.tradedesk_invites`) and Schwab proxy as TradeDesk / CloudScanner.
  The browser sends only the signed-in user's Supabase JWT. The proxy key is never in this repo or the page.
- Schwab calls are paced at 600 ms (about 100 a minute; Schwab allows about 120 a minute per app, shared with TradeDesk).
  First scan of the day: 3 calls per ticker (1-minute bars for 10 days, 30-minute RTH bars for 60 days, 1 year daily).
  Later scans: 1 call per ticker (new 1-minute bars). Bars are cached in IndexedDB (`ripcloudscanner` / `bars`).
- The 30-minute bars sit in the engine's `m5` slot. `tabs._hourly` only resamples them to 1H bars anchored at 9:30,
  which gives the same hourly OHLC as 5-minute bars.
- Today's daily bar is dropped from the cached daily history; the engine rebuilds today from 1-minute bars
  (`pace_rvol` then uses scale 1.0, same as Schwab's own daily bar would give).
- Research and education only. No orders, no account data: the proxy is read-only market data.

## 2026-12-03 — Live page created
- **Request:** Ankit (voice call, relayed): give the scanner a link and wire Schwab the way CloudScanner does; then
  "Use Dashboards" when asked where to host it. CloudScanner left untouched.
- **Change:** new `RipCloudScanner/`: CloudScanner's sign-in gate (Google or emailed link, invite check),
  `worker.js` (Pyodide + Schwab fetch + IndexedDB cache), all 21 desk tabs with GO/WAIT counts, regime banner,
  side/status/ticker filters, row detail, a TradingView "Chart ↗" button on every row, Schwab re-auth banner,
  ticker list (Core 147, or Core + stream names 230, plus custom tickers), auto rescan after each 10-minute bar close
  while the market is live, `?asof=YYYY-MM-DDTHH:MM` (ET) replays a moment from the cached 10 days.
- **Version:** v1-2026-12-03a (`PY_VER` 2026-12-03a).
- **Verified:** partial. In node, the real `worker.js` with a stand-in Schwab proxy serving the saved Dec 2 bars
  produced results identical to the CPython replica on all 22 tabs and the regime (first scan 186 calls, cached rescan
  62 calls, still identical); re-auth (503) path shows the banner. UI tested in jsdom with stubbed sign-in: every tab's
  row count matches the engine, 296 chart buttons all point at tradingview.com, filters and row detail work.
  **Not verified:** real sign-in, a live Schwab session (Supabase is unreachable from the build VM), and the page
  in a real phone browser. If Google sign-in lands on another app, add
  `https://apatel85.github.io/Dashboards/RipCloudScanner/` to Supabase Auth → Redirect URLs.
