# AGENTS.md — AI agents read this first

This repo (`apatel85/Dashboards`) hosts Ankit's live web apps, one directory per app.
It is **PUBLIC** — never put secrets, API keys, or personal data in any file here.

## Pickup protocol
1. Read that app's `AGENTLOG.md` **FIRST** (newest entry at top). It logs every update:
   date, what was requested, what changed, version, verification status.
2. `Verified: no` or `awaiting on-phone confirmation` means the fix is **NOT proven** —
   do not build on it as if it works. Re-verify against the user's actual failing case.
3. Standing decisions live in each log's Decisions section — don't re-litigate them.

## Test before publish (test copy, then live)
Three branches, three jobs:
- `main`: where work lands. Bots push data here. Nothing on main is public by itself.
- `staging`: the test copy. Cloudflare builds it at **https://staging.apatel-dashboards.pages.dev/Dashboards/<App>/**
  (same paths as live). It sits behind the same Cloudflare Access login as live.
- `live`: production at https://apatel-dashboards.pages.dev/Dashboards/<App>/. Only `live` builds production.

Every feature or fix follows these steps:
1. Commit to `main` (or a feature branch), with the app's AGENTLOG entry set to `Verified: no`.
2. Put it on the test copy: `git push -f origin HEAD:staging`. `staging` is a throwaway pointer that
   nobody commits to, so a force push is expected. One push = one Cloudflare build.
   It shows one version at a time: if another session is testing there, wait for it to finish.
3. Test on the test copy in the project's browser: open the changed app, run the real-file and
   on-screen tests that match the change (import the actual file, tap the actual buttons, phone width too).
   The Access login asks for an emailed code: ask Ankit before each sign-in, then use the code
   from his mail once. Record what was tested in the AGENTLOG entry (`Verified on staging: yes/no`).
4. Only after the test copy passes and Ankit says to publish: `git fetch origin && git push origin main:live`
   (fast-forward only, never force). Then confirm the Cloudflare check on that commit says
   "Deployed successfully".

Data on the test copy:
- The test copy must never write to live tables. Test data goes in schema `staging` of the
  Supabase project Master_Apps_DB (no new project; the free plan allows 2 and both are in use).
- An app that writes data picks its schema by hostname before its first test, e.g.
  `const IS_TEST = location.hostname.startsWith('staging.');` then
  `createClient(URL, KEY, { db: { schema: IS_TEST ? 'staging' : '<live schema>' } })`.
  Create that app's tables in `staging` (same columns, RLS on, sample or copied rows) the first time.
- Apps that write and need this switch before their first data test: WagWise, TradeDesk (invites,
  Schwab tokens), CricMaxConnect (`cricmax`), DealFinder (`dealfinder`), PinAdmin and gate.js (PIN
  tables), CloudScanner, RipCloudScanner, TradeGenie. Read-only pages need nothing.
- Edge functions (gemini-proxy, schwab-market-data, parse-care-image, invite-member,
  schwab-oauth-callback) only answer origins on their allow-list; add
  `https://staging.apatel-dashboards.pages.dev` before testing an app that calls them.
- Sign-ins that return to the app (Supabase Auth, Google, Schwab) need the staging address on
  their redirect or origin lists. Those settings are Ankit's to change.

Limits: Cloudflare free plan = 500 builds a month across all projects (about 25 used a month
in Dec 2026, mostly publishes). Push to `staging` only when ready to test, not per commit.
Add no new GitHub Actions workflows for testing: the repo's Actions minutes are already tight.

## Apps
| Dir | App |
|---|---|
| TradeDesk/ | stock research hub |
| WagWise/ | dog-care PWA |
| EarningAnalysis/ | weekly earnings calendar (React; refreshed Fridays by `update-earnings.yml`) |
| DealFinder/ | grocery flyer prices near a ZIP |
| ClearanceFinder/ | store clearance near home |
| WeeklyStatDashboard/ | NFL weekly projections |
| IPTVGuide/ | TV guide file for TiviMate, built daily |
| InvestIQV2/ | real-estate finder (the only InvestIQ version; older copies are on branch archive/2026-12-25) |
| AppRepoTracker/ | master list of every app, with links and versions |
| QuixeraDev/ | QA Capture dashboard + extension |
| QuixeraDemo/ | Quixera UX demo replica (live app is read-only, never touch) |
| PointsPlanner/ | award-points planner (balances in browser only) |
| RipCloudScanner/ | live Ripster cloud scanner replica (Schwab via TradeDesk sign-in; rules from private repo apatel85/RipCloudScanner) |
| SavedReels/ | saved Facebook reels digest; agents read `SavedReels/data/agent-briefs.jsonl` (spec `SavedReels/AGENT_BRIEF_SPEC.md`) |
