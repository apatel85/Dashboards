# AGENTLOG — PointsPlanner

## Decisions
- Free first: no paid award-search API. Searching is by hand on free sites; this page does the maths.
- Balances are typed in by the user and kept only in the browser (localStorage key `pointsPlanner.v1`). Never commit balances, member numbers or any personal data: the repo is public.
- Transfer data lives in `data.js` with a source and check date per currency. Re-check before relying on it.
- No scraping of point.me, airline or award-search sites.

## 2026-12-02 — v1.0.0 — Initial publish
- **Request:** Ankit asked for a personal point.me-style planner as a web page in this repo, where he types in his points balances and the page does the calculations.
- **Change:** New `PointsPlanner/` app: `index.html` (UI, PIN gate), `data.js` (Chase Ultimate Rewards, Capital One and Marriott transfer partners and ratios, checked Dec 2, 2026), `calc.js` (pure maths: transfer steps, minimums, live transfer bonuses, Marriott's 3:1 with 5k per 60k bonus and 10k for United). Features: editable balances with add/remove programs and types; Price a seat (program, miles, passengers, taxes, cash fare) showing each covering currency, points to move, shortfall, cents-per-point and booking steps; partner matrix; trips watch list (EWR/PHL to AMD, Jan 29 to Feb 19, 2027 as the starting row) with links to free search sites; export/import/reset.
- **Sources:** Capital One's own transfer page (Nov 2, 2026); Marriott's Points to Miles page (read Dec 2, 2026); Chase list from AwardWallet's transfer table (Dec 1, 2026), because Chase shows its list only after sign-in. Chase's 1,000-point step is assumed, not stated by that source.
- **Verification:** calc.js unit checks in Node (ratios, steps, minimums, Marriott block bonus, expired bonuses, Hyatt Preferred vs Reserve); page run in jsdom with sample balances (add/remove/change type, pricing, reload persistence), no script errors. Not yet checked on the live Pages URL or on a phone. **Verified: no** until checked live.
