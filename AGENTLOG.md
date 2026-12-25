## 2026-12-25 — Repo: full review fixes (earnings refresh, WagWise time label, dead files)
- Request: Ankit asked for a review of every project: fix what is certain, list the rest.
- Changed:
  - Merged `live` into `main` (its one extra commit was already on main), so `git push origin main:live` is a fast-forward again.
  - EarningAnalysis: the Friday refresh failed 10 weeks in a row (the build source became a redirect page on Oct 15, and the paid data key was never set). The workflow now uses the keyless script, builds from `index.dev.html`, then `scripts/postbuild.mjs` puts back the PIN gate and the redirect page. An empty result now fails the run instead of replacing good data.
  - EarningAnalysis page: fields the free sources cannot supply (short interest, guidance accuracy, last quarter's revenue estimate, insider, Congress and 13F trades) now read "No data" instead of a default number, and the model treats them as neutral.
  - WagWise v3.33.3: "1h 60m" now reads "2h 0m". Test harness runs again (missing browser stubs): 51 pass, 5 fail on old expectations, not touched.
  - WeeklyStatDashboard: PIN gate tag restored (lost in the Week 16 rebuild). Any rebuild of this page must keep it as the first line in <head>.
  - Removed `etl_refresh.yml` (failed on all 139 December pushes) and `render.yaml` (both for CongressTradeTracker, archived Dec 5), `auto-deploy-zip.yml` (never installed as a workflow) and the 1-byte `CricMaxConnect_Tracker`.
  - AGENTS.md app list and README corrected.
- Undo: `git revert` this commit.
- Verified: build step and WagWise formatting tested locally; earnings run on GitHub passed (run 51859750791, 20 companies, Dec 29 to Jan 7, gate and redirect intact). WagWise not yet checked on his phone. Not published to live.

## 2026-12-25 — ClearanceFinder v1.5.3: weekly refresh (browser sweep, HD API blocked)
- Request: scheduled Friday weekly refresh (usage 24%, no deferral). HD GraphQL API returned HTTP 206 on first call, so full browser fallback: HD NJ 9 stores + VA 7 stores (3 passes), Lowe's W.Windsor/Hamilton/Alexandria/Fairfax Back Aisle, Walmart East Windsor/Hamilton pickup clearance.
- Changed: data.js 247 -> 141 deals (HD 08520 54, HD 22150 36, Lowe's 08520 15, Lowe's 22150 11, Walmart 08520 25; 131 >=40%, 67 >=60%, 86 NEW). Old-deal revalidation applied strictly: prior deals not re-confirmed in today's screened sweep removed (192 removed; screening was partial per store, so removal means not re-confirmed, not proven sold out). Browser-returned HD/Lowe's IDs and image URLs were identity-checked against product pages; wrong/404 IDs repaired by model search or dropped (2 Ergodyne lime clips dropped unverified). Cache-busters ?v=13.
- Verification: independent verifier PASS 8/8 (counts/math/first_seen carry/removals re-derived from source files, 0 untraced rows); all 75 unique images download-test 200; headless render 390/768/1280, 131 cards under Best>=40% default, no overflow/JS errors.

## 2026-12-23 — AppRepoTracker v1.0.21: P&L Dashboard 8.17.0
- Request: Ankit said "Publish to live" for P&L Dashboard 8.17.0 (QuickBooks Journal import fix, PR #50).
- Changed: P&L Dashboard entry updated to v8.17.0; tracker v1.0.21.
- Verification: pl-dashboard live at 24e1f43, Cloudflare Pages check succeeded.

## 2026-12-22 — Repo: test copy (staging) before publish
- Request: Ankit approved a test copy for every change, so helpers test before anything goes to live.
- Changed: AGENTS.md "Test before publish" (main -> staging test copy -> live; data test area = Supabase schema `staging` in Master_Apps_DB, created today; list of apps that need a hostname switch; build budget).
- Not yet live: Cloudflare preview builds for branch `staging` and Access on *.apatel-dashboards.pages.dev are Ankit's dashboard steps; the `staging` branch is created only after Access covers it, so the test copy is never public.
- Verification: docs only; no app code changed.

## 2026-12-19 — IPTVGuide v0.4.0: callsign fix + US2 source + aliases
- Request: Ankit reported CBS/AMC/Cinemax EPG missing; approved combined fix.
- Root cause: callsign extractor required 4-5 letters, missing 3-letter stations incl. CBS KYW Philadelphia.
- Changed: channels.csv regenerated (3-5 letter callsigns, -DT2/-LD suffixes, WEST stoplist, duplicate subchannel handling, Cinemax HD West/AMC+ aliases); build_epg.py multi-row matching + +/-& preserving normalization; sources.json adds epgshare01 US2.
- Result: 1,138 -> 1,247 channels with real listings (US LOCALS 824, US2 59). Outer/Thriller Max remain placeholder (closed Aug 2025).
- Verification: independent verifier FAIL round 1 (&XPLORE/AMC+ normalization), fixed, PASS round 2 (counts re-derived, 0 overlaps).

## 2026-12-19 — IPTVGuide v0.3.2: Supabase dispatch primary, GitHub cron backup
- Request: Ankit - GitHub dropped the Dec 19 10:10 UTC scheduled run; trigger via Supabase so runs arrive as manual dispatches.
- Changed: workflow schedule moved 10:10 -> 16:10 UTC (backup). Primary trigger: Supabase pg_cron 10:10 UTC -> pg_net workflow_dispatch (SQL in workspace iptv-epg/supabase-epg-trigger.sql; token in Supabase Vault, Ankit runs SQL).
- Verification: independent verifier reviewed SQL (3 fixes applied: pg_cron/pg_net install form, 10s timeout, empty search_path).

## 2026-12-18 — ClearanceFinder: HD pull GitHub Action (test)
- Request: workaround for HD API rate-limit (206/403 from local VM) — GitHub workflow/action like DealFinder/EPG/paper-bot setups, manual trigger.
- Changed: .github/workflows/clearancefinder-hd.yml (workflow_dispatch, stores input, manual-only until test passes), ClearanceFinder/pipeline/hd_pull.py + searchModel.graphql (16 stores both ZIPs, steep tiers, cap 30 non-home, polite 2.5s, honest UA, commits hd-rows.json/hd-summary.json back; exits nonzero if all stores blocked).
- Verification: py_compile clean; live test dispatch next.

## 2026-12-18 — ClearanceFinder v1.5.2: old-deal revalidation rule + Ryobi brush removed
- Request: refresh must revalidate old deals; if available at another selected location show that, if nowhere selected remove it (RYOBI brush example).
- Changed: ClearanceFinder data.js/index.html (?v=12), 247 deals. RYOBI EZClean brush RY3112SB removed — verified Dec 18 evening not in stock / not on clearance at East Windsor or any of 8 surrounding NJ stores (ship-to-store $49.97 only). REFRESH.md + Friday/Tuesday cron bodies updated: prior deals must be re-confirmed in stock to stay; API-blocked fallback must browser-recheck prior rows, unrecheckable removed/labeled unverified.
- Verification: counts/math re-derived locally (247, 231 >=40%, 0 math violations, Ryobi absent).

## 2026-12-18 — IPTVGuide v0.3.1: daily guard thresholds raised
- Request: Ankit approved pushing the guard fix before the first unattended run.
- Changed: epg-daily.yml collapse guard raised to v0.3.0 scale (real >=900 ch / >=90,000 programmes, full >=3,800 / >=150,000) plus per-source floors EPGTalk US >=100 and epgshare01 US LOCALS >=600; India sources deliberately floorless.
- Verification: independent verifier PASS (baseline publishes; US LOCALS death, EPGTalk death, and aggregate collapse all blocked; India IN4 loss still publishes by design).

## 2026-12-18 — IPTVGuide v0.3.0: US locals + country-aware matching
- Request: Ankit asked whether local US channels and India/US programming were mapped correctly.
- Changed: added NBC/ABC/CBS/FOX/PBS/CW/MY local categories + epgshare01 US LOCALS source + callsign matching (769 local stations matched); country-aware source preference so India feeds no longer take US schedules of same-named channels. Guide now 4,035 channels / 1,137 real-schedule / 183,306 programmes incl. placeholders.
- Verification: independent verifier PASS (counts reconcile, KATU Portland + Zee Cinema spot-checks correct, secrecy scan clean; caveat: 14 cross-country global-channel picks, &FLIX identity unverified).

## 2026-12-18 — IPTVGuide v0.2.0: daily EPG refresh deployed
- Request: Ankit approved deploying the daily refresh to the Dashboards repo.
- Changed: IPTVGuide/{build_epg.py,add_placeholders.py,sources.json,channels.csv} + .github/workflows/epg-daily.yml (cron 10:10 UTC daily + manual; public XMLTV sources only, no provider credentials; honest placeholders for loop channels; collapse guard keeps last good guide; publishes IPTVGuide/guide.xml.gz in place so the TiviMate redirect link never changes).
- Verification: independent verifier PASS (YAML/paths/CLI, channels.csv secrecy scan 0 credentials/URLs, guard simulation at 364 real ch/45,873 programmes and 3,308 ch/98,865 full, fail-safe publish). TiviMate attach confirmed on Xtream by Ankit Dec 18; Stalker check pending.

## 2026-12-18 — IPTVGuide v0.1.0: EPG guide published
- Request: Ankit asked for a public GitHub-hosted EPG link TiviMate can fetch (Muse file link returned 403 to the app).
- Changed: added IPTVGuide/test-guide.xml.gz (3-channel attach test) and IPTVGuide/guide.xml.gz (3,308 filtered channels, 98,865 programmes: 364 real-schedule channels from public XMLTV + honest placeholders for loop channels). No credentials/stream URLs.
- Verification: both Pages URLs return 200; test guide gunzips with 108 TEST GUIDE programmes. TiviMate attach result pending Ankit's check. Daily auto-refresh not yet wired.

## 2026-12-18 — ClearanceFinder v1.5.1: weekly refresh (HD API blocked)
- Request: Friday weekly refresh, ZIPs 08520 (20 mi) + 22150 (10 mi), all three retailers; usage 13% at gate.
- Changed: ClearanceFinder/index.html (?v=11 cache-busters), data.js. 248 deals / 18 stores / 232 >=40% (was 205/16/191). Lowe's (63) + Walmart (30) fully re-swept Dec 18 browser Back Aisle/clearance, >=40%, images on all rows; 65 prior Lowe's/Walmart deals not re-found removed. Home Depot GraphQL API returned HTTP 403 for every NJ+VA store (Akamai, retested), so browser fallback screened subset added 45 new + 2 updated HD rows (incl. first Annandale VA #4640 + Falls Church VA #4608 rows); prior HD rows kept and HD removals deferred until a successful API sweep — header label states HD data Dec 11-18 (API blocked). 6 browser rows with placeholder-looking image URLs excluded as unverifiable. 108 new deals (first_seen 2026-12-18).
- Verification: independent verifier PASS (counts/math/sort/dups/first_seen/removals re-derived, data.js == all-retailers.json); headless render 390/768/1280, 232 cards under Best >=40%, no overflow/errors. Design unchanged (v1.5.0 retail theme).
- Known limits: HD rows Dec 11-17 may include sold-out items until API access returns; Alexandria/Hybla Valley/Merrifield/Fairfax Circle HD VA still no rows; no VA Walmart store rows.

## 2026-12-17 — ClearanceFinder v1.5.0: ZIP 22150 stores + store search
- Request: add stores within 10 mi of ZIP 22150; API route where possible; search box in All Stores dropdown (name/number/ZIP); ZIP-radius model going forward.
- Changed: ClearanceFinder/index.html, app.js, style.css, data.js (?v=10). 205 deals / 16 stores / 191 >=40%. Added Springfield VA HD #4617 top 30 steepest via federation-gateway API (83 steep of 309 listed), Lowe's Alexandria VA #0715 (25) + Fairfax VA #3274 (21) browser sweep, all images. Store dropdown search filters by name, store number, retailer, ZIP.
- Verification: independent verifier PASS all checks (counts, math 0 violations, no dups, 205/205 images, data.js row-for-row, gate.js first, cache-busters); render 390/768/1280 no overflow, chrome 189px.
- Known gaps: other 6 HD stores within 10 mi of 22150 rate-limited (HTTP 206) after Springfield, retry on weekly refresh; no VA Walmart store rows (connector returns shipping only).

## 2026-12-13 — ClearanceFinder v1.4.0: Sort button next to Filters
- Request: sort control beside Filters so sorting does not require expanding the filter section.
- Changed: ClearanceFinder/index.html, app.js, style.css, data.js (?v=9). Sort dropdown (7 options incl. Newest/Oldest) in sticky search row; sort select removed from Filters panel; non-default sort counts in filter badge.
- Verification: independent verifier PASS 3/3; render 390/768/1280 dark+light, 115 cards, no overflow/errors.

## 2026-12-13 — ClearanceFinder v1.3.0: newest/oldest sort, NEW flag, removal rule
- Request: sort newest-to-oldest deal; refresh flags new items with when found; previous deals no longer valid/present get removed.
- Changed: ClearanceFinder/index.html, app.js, style.css, data.js (?v=8). Every row first_seen (backfill HD 2026-12-11, Lowe's/Walmart 2026-12-13); green NEW badge when first_seen within 7 days of refresh; "Found <date>" on cards; Sort Newest/Oldest first. REFRESH.md + Friday cron: carry first_seen forward, new=today, missing deals removed (failed retailer keeps prior rows).
- Verification: independent verifier PASS 4/4 (129 rows, first_seen 80/30/19, math 0 violations, sort/badge code, ?v=8); render 390/768/1280 dark+light no overflow/errors.

## 2026-12-13 — ux-design-skill: Mock B is a baseline, not the default
- Request: Ankit — note in the skill file that Mock B is just a baseline; agent should consider other designs and use judgment for best UX.
- Changed: ux-design-skill/SKILL.md section 2 (same note added to local working copy). ClearanceFinder Retail theme cited as the example.
- Verification: note present in both copies; no other skill content changed.

## 2026-12-13 — ClearanceFinder v1.2.0: UX redesign, retail theme, store dropdown
- Request: UX/UI optimized per GitHub ux-design-skill v1.2.0 (global gate); compact header/tiles; list/small/large grid choice; store dropdown (all/single/multiple) on mobile+desktop; Lowe's pictures missing; design options offered, Ankit picked Retail deal-hunter and said publish.
- Changed: ClearanceFinder/index.html, app.js, style.css, data.js (?v=7). Sticky chrome 189px (title+store dropdown+Best>=40% toggle+search/Filters/view toggle); filters+stats collapsed; compact tiles; view mode remembered; retail theme light+dark. Data unchanged 129 rows (HD 80 Dec 11 + Lowe's 30 + Walmart 19), 115 >=40%; Lowe's images backfilled 30/30.
- Verification: independent verifier PASS 5/5 (129 rows row-for-row, math 0 violations, images 30/30, gate.js first, ?v=7, no dead refs); headless render 390/768/1280 dark+light, 115 cards, no overflow/errors. Phone check = final gate.
- Note: HD API refresh blocked HTTP 403 Dec 13 evening; next Fri Dec 18 8am weekly refresh.

## 2026-12-13 — ClearanceFinder v1.1.0: Lowe's + Walmart, Best-overall tab
- Request: add Lowe's and Walmart store-level markdowns; Best overall >=40% tab first, then a tab per store, best deal on top, qty in stock where obtainable; efficient data method per retailer.
- Changed: ClearanceFinder/index.html, app.js, style.css, data.js. Tabs (Best >=40% default / All / 13 store tabs), retailer on cards, qty shown or "Qty not shown". Data: HD 80 (Dec 11) + Lowe's 30 (W. Windsor #1185, Hamilton #1046, Back Aisle pickup qty) + Walmart 19 (East Windsor #3266, Hamilton #2518, pickup, no exact qty) = 129 rows, 115 >=40%.
- Verification: independent verifier PASS 6/6 (counts, math 0 violations, no dup keys, data.js row-for-row, tabs/sort/null-stock, URL domains); headless Chromium 390px render 115 cards, 15 tabs, no crash. Phone check pending.
- Note: HD API refresh rate-limited (HTTP 206) Dec 13; retry scheduled same evening. Lowe's/Walmart are screened >=40% subsets, not exhaustive.

# AGENTLOG — Dashboards (repo root)

## 2026-12-13 — v1.0.1 — ClearanceFinder: last-refreshed timestamp + weekly refresh schedule
- **Request:** Ankit asked for a weekly refresh (same usage-limit rule as Saved Reels: defer to Tuesday if close to the weekly limit) and a last-refreshed timestamp at the top of the app.
- **Change:** Header now shows "Last refreshed: <date> · v<version>" from window.META in data.js (currently Dec 11, 2026 data). Weekly refresh scheduled Friday ~8am ET (clearance cuts land mostly Tue–Fri, Thursday largest), deferring to Tuesday ~6am ET at ≥80% Muse weekly usage. Cache-busters bumped to ?v=2.
- **Verification:** Headless Chromium render at 390px — timestamp shows, 80 cards, no overflow.

## 2026-12-13 — v1.0.0 — ClearanceFinder added (Home Depot clearance dashboard)
- **Request:** Ankit asked for an interactive dashboard of the Dec 11 Home Depot clearance sweep (East Windsor 08520 + stores within 20 miles), hosted on GitHub.
- **Change:** Added `ClearanceFinder/` (index.html, style.css, app.js, data.js) — 80 verified clearance rows (43 East Windsor + 37 steep at 8 surrounding stores), 61 unique products, card grid with image/price/discount/store/stock/aisle/link, search + store/category/discount/distance filters, sort, best-per-product toggle, detail view with per-store comparison, localStorage shortlist. Shared PIN gate tag included. Prices/stock are Dec 11, 2026 readings.
- **Verification:** Local headless-Chromium render at 390px/1280px (80 cards, ≥60% filter = 15, best-per-product = 61, no overflow) + independent verifier re-deriving counts/math from source data before push.

## 2026-11-24 — v1.0.0 — Shared PIN gate rolled out to static apps
- **Request:** Ankit asked for a password gate on every hosted app: PIN for the apps, portfolio stays open.
- **Change:** Added shared `gate.js` at the repo root (served at /Dashboards/gate.js) and injected `<script src="/Dashboards/gate.js"></script>` into the `<head>` of 36 entry pages. The gate prompts for a 6-digit PIN, compares its SHA-256 hash (no plaintext PIN anywhere in the repo), and unlocks for the tab session via sessionStorage — one entry unlocks all apps on apatel85.github.io.
- **Excluded:** SelectedWork (portfolio, stays open per Ankit's pick); TradeDesk, PLDashboard, CricMaxConnect, WagWise (already gated by Supabase Auth).
- **Notes:** The PIN is a curtain, not a lock — a 6-digit hash is brute-forceable and the gate is client-side only. It keeps casual visitors out; it does not protect sensitive data.
- **Verification:** Live curl checks run after push — see main-chat report Nov 24, 2026.

## 2026-12-05 — Shared PIN changed (temporary)
- **Request:** Ankit asked to change the shared PIN for now (Dec 5).
- **Change:** `gate.js` PIN_HASH updated to the SHA-256 of the new PIN (no plaintext PIN anywhere in the repo). All 36 gated pages now unlock with the new PIN; session behavior unchanged (one entry per tab unlocks all gated apps).
- **Notes:** Temporary, deliberately weak PIN — Ankit will change it via the admin portal (in build). The PIN remains a curtain, not a lock.
- **Verification:** Live checks run after push — see main-chat report Dec 5, 2026.

## 2026-12-05 — Restored PIN gate tags on SavedReels + WeeklyStatDashboard
- **Found:** During the PinAdmin enumeration (Dec 5), both pages were found with no gate.js tag — lost in rebuilds (WeeklyStatDashboard Dec 2, SavedReels Dec 5), so both were ungated on live.
- **Change:** Re-inserted `<script src="/Dashboards/gate.js"></script>` as the first line in `<head>` of SavedReels/index.html and WeeklyStatDashboard/index.html (same placement as every other gated page). No other content touched.
- **Verification:** Live checks run after push — see main-chat report Dec 5, 2026.

## 2026-12-05 — PIN gate temporarily disabled (~1 hour)
- **Request:** Ankit asked to disable the PIN for ~1 hour (Dec 5 ~12:01 ET), then reactivate.
- **Change:** `gate.js` replaced with a no-op stub (no prompt, pages load normally). No other file touched; the PIN itself is unchanged and the previous gate.js will be restored by a scheduled job at ~13:02 ET.
- **Notes:** GitHub Pages may serve the cached real gate.js for up to ~10 minutes after this push.
- **Verification:** Live checks run after push — see main-chat report Dec 5, 2026.

## 2026-12-05 — PIN gate re-enabled after 1-hour disable

The temporary gate.js stub (commit ea4f6ca, ~12:01 ET) was replaced with the previous gate.js (commit e5e9867). The PIN itself never changed.

## 2026-12-05 — v2.0.0 — PinAdmin portal + Supabase-backed PIN config (gate.js v2)

- **Request:** Ankit asked for (1) the shared PIN changed for now, and (2) an admin portal to control the PIN for all PIN-gated apps — one global PIN for all apps at once, or a separate PIN per app — with Google login for himself only.
- **Change:**
  - New Supabase table `pin_config` (public schema; SQL in `PinAdmin` staging — run by Ankit in the SQL editor): one row per app slug plus a `global` row; PIN stored only as a SHA-256 hash. SELECT is open to anon/authenticated so the gate can read it; INSERT/UPDATE/DELETE only for the authenticated user apatel85@gmail.com (RLS).
  - `gate.js` v2 (repo root, replaces v1): on load it fetches `pin_config` from Supabase, derives the app slug from the URL path (first segment after /Dashboards/; root page = `home`), and uses the app's own row if present, else the `global` row. On ANY fetch failure (table missing, network, non-200, 3s timeout) it falls back to the baked-in hash (the current PIN), so apps never lock out. Session unlock now stores the entered PIN's SHA-256 hash; one entry per tab still unlocks every app sharing that PIN. Overlay UX, 6-digit validation and crypto.subtle SHA-256 unchanged. v1's literal `unlocked` flag is honoured only while the effective PIN is still the fallback hash.
  - New `PinAdmin/` app: Google sign-in (Supabase Auth, same project) + admin-only check for apatel85@gmail.com; anyone else sees "not authorized". Lists the gated app slugs — Main (24) and Archived (9) — with Global vs Custom status, a Global PIN section, per-app set/clear PIN, and an add-app field for future slugs. All PINs are hashed in the browser; only hashes are written. PinAdmin itself does NOT load gate.js — Google login is its gate.
  - Disable-all switch: new `pin_control` table (one row, id = 1) with `disabled_until` + `disabled_forever`; gate.js v2 reads it on every page load and skips the prompt while disabled. Timed disables re-enable automatically; "forever" needs Re-enable in the portal. PinAdmin has a "Disable all PINs" card: 15 min, 30 min, 1 hour, 4 hours, 1 day, Forever, plus Re-enable now. If the control row cannot be read, the gate stays ON.
  - Scope is the PIN-gated apps only: 24 Main slugs / 26 pages, plus 9 Archived slugs (33 slugs total). Excluded as before: SelectedWork (open portfolio); TradeDesk, PLDashboard, CricMaxConnect, WagWise (Supabase Auth).
- **Manual steps (Ankit):**
  1. Run `sql/pin_config.sql` in the Supabase SQL editor (seeds `global` with the current PIN hash; also creates the `pin_control` disable-all table — if you already ran the earlier copy of this file, running the new one just adds that table).
  2. In Supabase Dashboard → Authentication → URL Configuration → Redirect URLs, add `https://apatel85.github.io/Dashboards/PinAdmin/` (exact URL; the wildcard `https://apatel85.github.io/Dashboards/PinAdmin/**` also works).
- **Findings while building (fixed separately, not part of this push):**
  - `SavedReels/index.html` and `WeeklyStatDashboard/index.html` had lost their `<script src="/Dashboards/gate.js">` tag in later rebuilds (Dec 5 and Dec 2) and were ungated on live. The tags were restored in commit e5e98672 (Dec 5) and verified on live — both pages are gated again.
  - `PointsPlanner/index.html` gained a gate tag after the Nov 24 rollout and is now included (26 pages load gate.js across 24 Main slugs; 33 slugs total including Archived).
  - BFCMTracker, CloudScanner and RipCloudScanner never had the PIN gate and are not in scope; register them later via PinAdmin's add-app field if wanted.
- **Notes:** The PIN is still a curtain, not a lock — a 6-digit hash is brute-forceable and the gate is client-side only. The anon key in gate.js v2 and PinAdmin is public by design (same key already baked into WagWise/DealFinder); RLS is the boundary. No plaintext PIN anywhere in the repo.
- **Verification:** Independent verifier re-derived the counts from the repo tree + rollout commit 0b6639ab (24 Main slugs / 26 pages + 9 Archived slugs), checked the SQL seed hash equals the live gate.js hash, syntax-checked gate.js v2 + PinAdmin app.js, ran slug-derivation and disable-switch cases in Node (12/12 for the disable logic), and confirmed the anon key authenticates against Supabase REST. Ankit ran the SQL Dec 5 (pin_config `global` row + pin_control row verified live). Live checks after push: PinAdmin Google sign-in as apatel85@gmail.com, disable/enable end-to-end on a live page.

## 2026-12-05 — v2.1.0 — PinAdmin Main / Archive split

- **Request:** Ankit archived 12 apps off main (branch `archive/2026-12-05`) and asked the portal to list Main and Archive separately, with the DB listed accordingly.
- **Change:**
  - `PinAdmin/app.js`: `KNOWN_APPS` (33) split into `MAIN_APPS` (24 slugs / 26 gated pages) and `ARCHIVED_APPS` (9 slugs: CapitolPulse, CongressTradeTracker, DownturnWatchlist, KineticMusic, PawPulse, QuixeraUAT, TradeDeskV2, TrainAPuppyV2, VoiceInsight). `render()` builds two lists: Main renders as before (Set/Clear PIN); Archive renders an "Archived Dec 5, 2026" badge with no PIN input and no Set button — only "Delete row" (new `deleteRow()`) when a `pin_config` row exists, for DB cleanup. DB rows for slugs in neither list still appear under Main as "Registered in Supabase", as before. Counts shown live next to each heading.
  - `PinAdmin/index.html`: "Per-app PINs" card renamed "Main apps" (with count span); new "Archived apps" card with `#archive-list`; `.badge.archived` style added.
  - `README.md`: counts updated (24/26 + 9), Dec 5 update note, verifier checklist item 1 reworded.
  - No change to `sql/pin_config.sql` (it seeds only the `global` row) or `gate.js` v2 (slug derived from URL, no list).
- **Out of scope (never gated, never listed):** PL_CSO, Sales&COGS, BFCMTracker.
- **Verification:** `node --check` on app.js; MAIN/ARCHIVED lists checked programmatically against the live repo tree (every Main slug's folder on main; every Archived slug's folder gone from main, present on `archive/2026-12-05`). Independent verifier to re-derive before push (portal still staged, not pushed).
