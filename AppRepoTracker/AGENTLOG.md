# AGENTLOG — AppRepoTracker

## 2026-12-25 — v1.0.23 — InvestIQ v1 and InvestIQ Live archived
- Request: Ankit (Dec 25): "Do we have multiple copies of Invest IQ? If yes, then keep only one and archive the other one."
- Change: InvestIQ V2 stays. InvestIQ/ and docs/InvestIQ/ removed from main, full copies on branch archive/2026-12-25 (made at 6bfd7f3); both entries moved to Archived. Counts: 40 → 38 live, 14 → 16 archived, 77 entries unchanged. PinAdmin no longer lists the two pages.
- Verification: V2 uses its own files, Census Reporter (answers) and an optional RapidAPI key, nothing from the two copies. On main only, not published to live.

## 2026-12-25 — v1.0.22 — CSO Inventory v1 archived
- Request: Ankit (Dec 25): "Put CSO INventory on archive as not using that any more."
- Change: entry moved from "Other repos" to Archived and its broken link fixed (the repo has no main branch). Counts: 13 → 14 archived, 5 → 4 other, 77 entries unchanged. The public key can no longer reach the app's 9 tables in Master_Apps_DB (migration archive_cso_inventory_lock_public_access); no data deleted.
- Verification: 77 articles, tags balanced. On main only, not published to live. Archiving the GitHub repo itself is Ankit's step.

## 2026-12-22 — v1.0.20 — P&L Dashboard entry shows v8.16.0
- Request: Ankit (app-development, Dec 22): "Add .xlsx support" to the P&L Dashboard import, then "Merge and publish".
- Change: P&L Dashboard entry now shows v8.16.0 (Dec 22): Import Data takes .xlsx/.xls as well as CSV and asks which sheet. pl-dashboard PR #48 merged (de4b7fb) and published to live; Cloudflare Pages build passed. App Repo Tracker's own entry shows v1.0.20. Counts unchanged.

## 2026-12-22 — v1.0.19 — Categories with a filter; P&L Dashboard added; v9 archived
- Request: Ankit (app-development, Dec 22): add the P&L Dashboard if it isn't on the tracker, archive v9, and give each app a category so the tracker is easy to filter.
- Change: every entry has a Category (shown in its details) and a row of category buttons under the search filters the list: CSO & business 6, Client work 28, Trading & investing 15, Personal & home 15, Career 2, AI & dev tools 11. New Live entry "P&L Dashboard" (apatel85/pl-dashboard v8.15.0, Cloudflare apatel-pl-dashboard.pages.dev/pl-dashboard/, admin page). PLDashboard/ (v9.0.0) archived: branch archive/2026-12-22 made at 7961bdb, folder removed from main, entry moved to Archived with the branch link. Counts 76 → 77 entries, 40 live (one in, one out), 12 → 13 archived. App Repo Tracker's own entry shows v1.0.19.
- Checks: nothing outside PLDashboard/ links to /Dashboards/PLDashboard/ (only a gate.js comment and docs mention it). 77 articles; each category button shows the right count in a headless browser test with no script errors.

## 2026-12-22 — v1.0.18 — TradeGenie and Daily Market Brief moved to Cloudflare
- Request: Ankit — "Yes, do both" (app-development, Dec 22): move every app that was only on github.io to Cloudflare, add the new links to the tracker and publish, then make the Dashboards repo private.
- Change: TradeGenie and Daily Market Brief were the only tracker entries whose links pointed at github.io. Both were copied into Dashboards (TradeGenie/, DailyMarketBrief/) and their entries moved from "Other repos & side branches" to the top of Live Apps with host-free links (/Dashboards/TradeGenie/, /Dashboards/DailyMarketBrief/). Counts 38 → 40 live, 7 → 5 other; 76 entries unchanged. App Repo Tracker's own entry shows v1.0.18.
- Verification: 76 articles, tags balanced, both target folders exist on main.

## 2026-12-20 — v1.0.17 — Added Weekly SavedReels review
- Request: Ankit (vidreel-analyzer, Dec 20) asked for the weekly Wednesday reels review, with its change log in GitHub, to be added to the tracker.
- Change: new Automations entry "Weekly SavedReels review" (Wednesdays 2:13pm ET; log and runbook in skills-library reels-review/; briefs data in SavedReels/data/brief-headers.json, rebuilt by the savedreels-briefs.yml Action). App Repo Tracker's own entry shows v1.0.17. Counts 75 → 76 entries, 1 → 2 automations.
- Verification: 76 articles, tags balanced. On main only; not published to Cloudflare live (Ankit's call still open).

## 2026-12-20 — v1.0.16 — Tracker brought in line with the repos
- Request: Ankit — "Fix the tracker" (vidreel-analyzer, Dec 20), answering the offer after the Dec 19 apps master list (Google Sheet "Apps master list: GitHub and Cloudflare links").
- Change: Live Apps gains ClearanceFinder (v1.5.2), IPTV Guide (EPG feed, v0.4.0) and InvestIQ V2 (moved from the top of the Mocks block, where it showed under Archived; it is still on main and opens). Archived gains the 6 folders on archive/2026-12-05 that were missing (CapitolPulse, CongressTradeTracker, PawPulse, PL_CSO, Sales&COGS, TradeDeskV2). New section "Other repos & side branches": TradeGenie, Daily Market Brief, CSO Inventory v1, Daily Sector Briefing, VoiceFlow AI (latest release tag), Quixera Library Simple, and Simba Telemetry (flagged missing, dead link removed). App Repo Tracker's own entry now links the page and shows v1.0.16. InvestIQ (v1) note: page title reads "InvestIQ Live". Counts 61 → 75 entries, 36 → 38 live, 9 → 8 mocks (InvestIQ V2 had been counted there), 6 → 12 archived, 7 other.
- Verification: 75 articles and 6 sections, tags balanced; every /Dashboards/ link points to a folder on main. GitHub Pages checked Dec 20: 75 entries, 38 live, new section shows. Not yet published to Cloudflare live: main also holds the Dec 19–20 SavedReels refreshes, which drop the v2 agent briefs that live still has, so publishing waits for Ankit's call.

## 2026-12-12 — v1.0.15 — Catalog sweep: 9 apps added, 4 links made host-free
- Request: Ankit — "yes." to adding the 9 Dashboards apps missing from the tracker, pointing the 4 entries added earlier today at Cloudflare, committing to main and publishing to live.
- Change: added CareerLaunch, Selected Work (public), SavedReels, KRCA 2-Week Marketing Plan (public), Earnings Tracker, Congress & White House Trade Tracker, InvestIQ (v1), InvestIQ Live and TrainAPuppy at the top of Live Apps. CloudScanner, RipCloudScanner, PinAdmin and Points Planner links changed from https://apatel85.github.io/Dashboards/<App>/ to /Dashboards/<App>/. Selected Work and KRCA link to the public Cloudflare project (apatel-public.pages.dev). Counts 52 → 61 entries, 27 → 36 live apps. Nothing else changed.
- Not added: apps archived Dec 5 (CapitolPulse, CongressTradeTracker, PawPulse, PL_CSO, Sales&COGS, TradeDeskV2), side-branch-only folders (QuixeraLibrarySimple, VoiceFlowAI) and apps in other repos — not checked.
- Verification: 61 articles, tags balanced; live check on Cloudflare after publish (see below).

## 2026-12-06 — v1.0.14 — App links made host-free
- Request: Ankit — "Yes, commit it" (fix the app links so they work on both GitHub Pages and Cloudflare, ahead of the Cloudflare move).
- Change: all 40 app links changed from https://apatel85.github.io/Dashboards/<App>/ to root-relative /Dashboards/<App>/ (title link and Open button for 20 entries). Nothing else changed. SimbaTelemetry/ link points to a folder that is not in this repo (already broken before this change).
- Verification: file compared to the previous version with only the href prefix swapped (identical); every target folder except SimbaTelemetry/ exists. Live check after deploy pending.

## 2026-11-12 — v1.0.13 — UX Design Skill entry updated to v1.1.0
- Request: push the updated ux-design skill (Navigation N1–N12) to GitHub as v1.1.0 and update the tracker (Ankit, App Sprints chat, 2026-11-12).
- Change: "UX Design Skill" entry updated from v1.0.0 to v1.1.0 (Updated 2026-11-12); description now notes the Navigation section is the N1–N12 decision from the Nov 12 navigation debate; source line updated to v1.1.0.
- Verification: tracker index verified byte-identical to the edited copy; live tracker page returns HTTP 200 and shows v1.1.0.

## 2026-11-12 — v1.0.12 — Added UX Design Skill entry
- Request: publish the ux-design skill to GitHub with version control and add it to the App Repo Tracker (Ankit, App Sprints chat, 2026-11-12).
- Change: added "UX Design Skill (v1.0.0)" at the top of Documents / Plans (the global design standard — SKILL.md + skill.yaml, version-controlled at ux-design-skill/ on GitHub; a skill, not an app, so no live URL). Counts updated to 45 entries / 9 documents / plans.
- Verification: entry links to the GitHub folder; tracker still loads.


## 2026-11-12 — v1.0.11 — Added App Sprints entry
- Request: standing rule — every new app/dashboard gets an App Repo entry by default; updated directly in GitHub, Muse artifact not touched.
- Change: added "App Sprints" at the top of Live Apps (adaptive intake form for Phase 0 research sprints before any new app is designed; three classifier questions branch to relevant follow-ups, five intake questions, submit generates JSON + plain-text brief for the App Sprints side chat; one folder per request under sprints/<name>/ with intake.json and research-receipt.md; daily watcher runs Phase 0 for new intakes only; first sprint TradeDesk revamp, Receipt ready). Live Apps stay sorted most-recent-first, so the Nov 12 entry leads. Counts updated to 44 entries / 27 live apps.
- Verification: entry links to the live Pages URL; on-device confirmation pending.

## 2026-11-11 — v1.0.10 — Added Skill Library Demo entry
- Request: standing rule — every new app/dashboard gets an App Repo entry by default; updated directly in GitHub, Muse artifact not touched.
- Change: added "Skill Library Demo" at the top of Live Apps (fresh, radically simpler rebuild of the Skill Library redesign after the full builder was judged too confusing: 5-step plain-word journey Start / Build / Sub-skill / Publish / Program, one screen = one job = one primary button, 640px max width, 48px tap targets, helper line on every screen; opens with one small labeled example library with one-tap Start empty; browser-local data with Export/Import JSON and Reset to blank; stage map, per-level assessment definitions, stage-filtered program curriculum, coach view with drills first, one pathway settings screen; Access/Versions tabs, separate suggestion queue and drill-bank views, 4-board import, copy-to-new-sport, guidance toggle, shortcuts and change-marker chrome all cut; link to SkillLibraryDemo/, Updated 2026-11-11, thread Quixera Enhancement — Nov 11, 2026). Live Apps stay sorted most-recent-first, so the Nov 11 entry leads. Counts updated to 43 entries / 26 live apps.
- Verification: entry placement and counts checked in the pushed index.html; Pages URL re-checked after deploy.

## 2026-11-11 — v1.0.9 — Added Skill Library Builder entry
- Request: standing rule — every new app/dashboard gets an App Repo entry by default; updated directly in GitHub, Muse artifact not touched.
- Change: added "Skill Library Builder" at the top of Live Apps (working rebuild of the Skill Library redesign: starts completely blank with browser-local data, Export/Import workspace JSON and Reset to blank; 3-step Create library shell with template, 4-board spreadsheet import, copy to a new sport, or scratch; full-page sub-skill editor with Stage map and assessment definitions; shared drill bank; Library page with Tree/Progression/Drills; edit shell with change markers and publish review; Pathways in Academy settings; program builder with stage-filtered curriculum (classes out of v1); coach mobile view; suggestions queue; link to SkillLibraryBuilder/, Updated 2026-11-11, thread Quixera Enhancement — Nov 11, 2026). Live Apps stay sorted most-recent-first, so the Nov 11 entry leads. Counts updated to 42 entries / 25 live apps.
- Verification: entry placement and counts checked in the pushed index.html; Pages URL re-checked after deploy.

## 2026-11-11 — v1.0.8 — Added Market Research Runner entry
- Request: standing rule — every new app/dashboard gets an App Repo entry by default; updated directly in GitHub, Muse artifact not touched.
- Change: added "Market Research Runner" at the top of Live Apps (new site that runs market research: framing wizard, eight-phase workspace with competitor/SWOT/leverage/cost builders, commission brief with Copy for the Market Research chat, browser-local request queue, results library reading the viewer's published research; same shared-password gate as the viewer; link to MarketResearchRunner/, Updated 2026-11-11, thread Quixera Enhancement — Nov 11, 2026). Live Apps stay sorted most-recent-first, so the Nov 11 entry leads. Counts updated to 41 entries / 24 live apps.
- Verification: entry placement and counts checked in the pushed index.html; Pages URL re-checked after deploy.

## 2026-11-11 — v1.0.7 — Added Skill Library — Redesign Demo entry
- Request: standing rule — every new app/dashboard gets an App Repo entry by default; updated directly in GitHub, Muse artifact not touched.
- Change: added "Skill Library — Redesign Demo" at the top of Live Apps (interactive click-through mockup of the redesigned Skill Library: 9 screens — tour map, Libraries landing LB01, Library page LB20, Sub-skill page LB21, 3-step Create shell with 4-board import flow, Edit mode with change markers and publish review dialog, Pathways, 390px coach mobile view, Suggestions queue; sample data reconciled against the 88-board design export and the 62-row Excel review; link to SkillLibrary/, Updated 2026-11-11, thread Quixera Enhancement — Nov 11, 2026). Live Apps stay sorted most-recent-first, so the Nov 11 entry leads. Counts updated to 40 entries / 23 live apps.
- Verification: entry placement and counts checked in the pushed index.html; Pages URL re-checked after deploy.

## 2026-10-28 — v1.0.6 — Added Simplified Pricing Workflow Demo entry
- Request: standing rule — every new app/dashboard gets an App Repo entry by default; updated directly in GitHub, Muse artifact not touched.
- Change: added "Simplified Pricing Workflow Demo" at the top of Live Apps (one simplified pricing workflow covering all 32 membership and enrolment use cases, simulator with presets and live price maths, F0–F17 feature log, 13 red flags with fixes; link to PricingWorkflow/, Updated 2026-10-28, thread Quixera Enhancement — Oct 28, 2026). Live Apps stay sorted most-recent-first, so the Oct 28 entry leads. Counts updated to 39 entries / 22 live apps.
- Verification: entry placement and counts checked in the pushed index.html; Pages URL re-checked after deploy.

## 2026-10-28 — v1.0.5 — Added Membership & Enrolment decisions entry
- Request: standing rule — every new app/dashboard gets an App Repo entry by default; updated directly in GitHub, Muse artifact not touched.
- Change: added "Membership & Enrolment — Use Cases and Decisions" at the top of Live Apps (interactive draft decision aid: 32 use-case cards with model and coverage filters, 16 pickable open decisions with suggested defaults, four-tier decision tree with dependency connectors, Your choices summary; link to MembershipDecisions/, Updated 2026-10-28, thread Quixera Enhancement — Oct 28, 2026). Live Apps stay sorted most-recent-first, so the Oct 28 entry leads. Counts updated to 38 entries / 21 live apps.
- Verification: entry placement and counts checked in the pushed index.html; Pages URL re-checked after deploy.

## 2026-10-28 — v1.0.4 — Added Market Research Dashboard entry
- Request: standing rule — every new app/dashboard gets an App Repo entry by default; updated directly in GitHub, Muse artifact not touched.
- Change: added "Market Research Dashboard" at the top of Live Apps (password-gated single dashboard, one tab per research project, per-tab PDF export and scoped share links, link to MarketResearch/, Updated 2026-10-28, thread Quixera Enhancement — Oct 28, 2026). Live Apps stay sorted most-recent-first, so the Oct 28 entry leads. Counts updated to 37 entries / 20 live apps.
- Verification: entry placement and counts checked in the pushed index.html; Pages URL re-checked after deploy.

## 2026-10-28 — v1.0.3 — Added Quixera Program Pricing Research entry
- Request: standing rule — every new app/dashboard gets an App Repo entry by default; updated directly in GitHub, Muse artifact not touched.
- Change: added "Quixera Program Pricing Research" (Muse artifact, slug quixera-program-pricing-research) at the top of Live Apps — academy pricing research across cricket, soccer, tennis, badminton, baseball plus comparators, with a recommended Quixera pricing structure. Live Apps stay sorted most-recent-first, so the Oct 28 entry leads. Counts updated to 36 entries / 19 live apps.
- Verification: entry placement and counts checked in the pushed index.html; Pages URL re-checked after deploy.


## 2026-10-27 — v1.0.2 — Added QuixeraPrograms GitHub entry; sorted Live Apps by most recent update
- Request: add QuixeraPrograms to the master App Repo app; sort apps by most active first (read as most recently updated).
- Change: added "Quixera Startup Programs — GitHub Pages" to Live Apps (hosted copy of the programs dashboard, link to QuixeraPrograms/, Updated 2026-10-27). Live Apps re-sorted by Updated date descending (ties keep previous order; undated-Oct entry after dated October entries; unconfirmed dates last). Counts updated to 35 entries / 18 live apps.
- Verification: entry order and counts checked in the pushed index.html; Pages URL re-checked after deploy.


## 2026-10-27 — v1.0.1 — Added missing Ankit x Arpit Task Tracker entry
- Request: App Repo was missing the CricMaxConnect task tracker shared between Ankit and Arpit; going forward, update the GitHub app directly (Muse artifact no longer updated).
- Change: added "Ankit x Arpit Task Tracker" to Live Apps (after CricMax Connect): shared board with Ankit/Arpit/Group owners, Master Tracker sheet as source, link to CricMaxConnect/task-tracker.html, Updated 2026-10-25 (v2.1), bridge-deploy flag. Counts updated to 34 entries / 17 live apps.
- Verification: entry placement and counts checked in the pushed index.html; Pages URL re-checked after deploy.


## 2026-10-27 — v1.0.0 — Initial publish
- Request: host the App Repo master tracker on GitHub Pages, with an "Updated from" field naming the Muse thread each entry was last updated from.
- Change: published the tracker (33 entries: 16 live apps, 8 mocks/demos, 8 documents/plans, 1 automation; search + Flagged-only filter; standing rule that every new app/dashboard gets an entry by default, including its originating Muse thread) as a standalone page under AppRepoTracker/.
- Privacy note: Muse threads are private to the owner's Muse account — the tracker names threads (chat name + date) rather than linking out, since no public link format into a thread exists.
- Verification: exported from the Muse artifact app-repo-tracker; Pages URL confirmed after deploy.
