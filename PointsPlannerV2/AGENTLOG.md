# AGENTLOG — PointsPlannerV2

## Decisions
- Redesign of `PointsPlanner/` in the Departure board style (spec: `ux-design-skill/references/styles/departure-board.md`). The original page stays live until Ankit retires it.
- Reuses `../PointsPlanner/data.js` and `../PointsPlanner/calc.js` and the same localStorage key `pointsPlanner.v1`, so balances typed into v1 show up here. No balances, member numbers or personal data in any file: the repo is public.
- Theme: Auto, Light, Dark. Choice in localStorage `pointsPlanner.theme` (removed for Auto), applied in `<head>` before paint.

## 2026-12-02 — v1.0.0 — Departure board redesign
- **Request:** Ankit said the planner's UI and UX was horrible, picked style 1 (Departure board) from four mockups, and asked for a dark, light and auto theme switch.
- **Change:** New `PointsPlannerV2/index.html`. Bottom tab bar on phone (Plan a trip, Balances, Trips, Partners; Settings in the header), labeled rail at 768px and 1024px, two-column Plan and Balances at 1024px. Dark board with flap tiles for the route; verdict pill (WAITING, NO BALANCES, NO ROUTE, COVERED, SHORT) with the total in an aria-live region; results collapsed to one line each, BEST row marked; balances as cards with formatted numbers and remove-with-undo; trip cards that open Plan; filterable partner matrix that becomes rows on phone; Settings with the theme switch, Sapphire tier, cents-per-point values, backup save and load, and Clear everything behind an inline confirm.
- **Verification:** jsdom run with Ankit's balance figures: totals, United 80k x 2 COVERED from Chase using the United miles already held, Marriott amount, cents-per-point, Emirates SHORT, 34 partner rows and filter, theme persistence and Auto, v1 storage loads, no duplicate ids, no unlabelled controls, no script errors. Contrast computed for every text, control and status pair in both themes. **Not rendered:** no browser is available in the build session, so layout, fonts and dark mode were not seen at 320, 390, 768, 1024 or 1280px. **Verified: no** until Ankit checks it live on his phone and laptop.
