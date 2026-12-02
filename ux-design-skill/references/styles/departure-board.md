# Style: Departure board

A build-ready spec for the Departure board style. Saved 2026-12-02 when Ankit picked it for the Points Planner redesign (`PointsPlannerV2/` in the Dashboards repo is the reference build; its `<style>` block holds these exact tokens). Use it only after the user has picked this style under SKILL.md section 2; it never replaces a product's own brand tokens (see `product-profiles.md`).

## When to use it

- **Fits:** travel, transit, logistics, schedules, trackers, anything with codes, times and a go / no-go verdict. Works for personal tools that should feel purposeful rather than cute.
- **Avoid for:** long reading, wellness or family products, and products where yellow already means warning in the domain.
- **Direction line to state up front:** "An airport board: one dark board shows the route and the verdict, plain panels below hold the working."
- **Three settings:** sections vary strongly (one dark board, then calm light panels); motion is low (no flap animation by default); density is medium (lists collapse to one line per option, detail on tap).

## Tokens

Light on bare `:root`, dark under the theme rule at the end. Never hardcode a hex in a component, except the board's fixed light-on-dark text (the board is dark in both themes).

### Color, light

| Token | Value | Role | Contrast |
|---|---|---|---|
| `--bg` | `#eef1f4` | page ground | |
| `--panel` | `#ffffff` | panels, tab bar | |
| `--panel-2` | `#f5f7f9` | inputs, neutral pills, active rail item | |
| `--ink` | `#111821` | text | 15.8:1 on bg |
| `--muted` | `#4b5866` | secondary text, field labels | 6.4:1 on bg |
| `--faint` | `#5f6c7a` | captions, inactive tabs, uppercase labels | 4.7:1 on bg, 5.4:1 on panel |
| `--line` | `#d5dbe2` | decorative dividers, panel edges | |
| `--control` | `#7a8795` | input and button borders | 3.2:1 on bg, 3.7:1 on panel |
| `--signal` | `#f3b63f` | the board yellow: primary button fill, active tab bar, BEST pill | `--signal-ink` on it 9.8:1 |
| `--signal-ink` | `#111821` | text on signal | |
| `--signal-text` | `#8a5200` | yellow-family text on panels | 6.4:1 on panel |
| `--ok` / `--ok-tint` | `#136f40` / `#e2f3ea` | COVERED | 5.4:1 |
| `--bad` / `--bad-tint` | `#b3262c` / `#fbe7e7` | SHORT, errors, Remove | 5.5:1 |
| `--info` / `--focus` | `#1d5f9e` | links, focus ring 3px with 2px offset | 5.8:1 on bg |
| `--flap` | `#1b2430` | board background | |
| `--flap-split` / `--flap-edge` | `#0d1218` / `#2c3746` | flap tile face and border | |
| `--flap-text` | `#f3b63f` | letters on flaps | 10.4:1 on tile |
| `--toast-act` | `#f3b63f` | Undo text on the dark toast | |

Board text is fixed: `#e6ebf0` for values, `#b7c2cf` for meta, `#8f9cad` for labels and the "to" between codes (5.6:1 on `--flap`), `#4a586b` for control borders on the board.

### Color, dark

| Token | Value | Contrast |
|---|---|---|
| `--bg` / `--panel` / `--panel-2` | `#0e131a` / `#151c25` / `#1a2330` | |
| `--ink` | `#e6ebf0` | 15.5:1 on bg |
| `--muted` | `#a3afbd` | 7.7:1 on panel |
| `--faint` | `#8b98a8` | 5.8:1 on panel |
| `--line` | `#253141` | decorative |
| `--control` | `#6b7b8f` | 4.3:1 on bg, 4.0:1 on panel |
| `--signal` | `#f3b63f` (unchanged) | `--signal-ink` `#10151c` on it |
| `--signal-text` | `#f3b63f` | 9.5:1 on panel |
| `--ok` / tint | `#5fd09a` / `#173628` | 6.9:1 |
| `--bad` / tint | `#f08a8c` / `#3a1c20` | 6.4:1 |
| `--info` / `--focus` | `#8fc1ee` | 9.8:1 on bg |
| `--flap` / `--flap-split` / `--flap-edge` | `#1c2530` / `#0a0f15` / `#2c3848` | |
| `--toast-act` | `#7a4800` | on the light toast, 6.4:1 |

The tab bar and rail use `--bar`: `#ffffff` light, `#0b1016` dark. Panels get `0 1px 2px rgba(17,24,33,.08)` in light and no shadow in dark.

### Type

- **Display:** Barlow Condensed 700 (600 for subheads) for screen titles and panel headings. Fallback `"Arial Narrow", system-ui, sans-serif`.
- **Body:** IBM Plex Sans 400 to 600 for copy, labels and buttons.
- **Data:** JetBrains Mono 500 and 700, `tabular-nums`, for codes, balances, totals, pills and the small uppercase labels (12px, letter-spacing .1em).
- **Scale, ratio about 1.25, base 15px:** 12, 15, 19, 23, 29, 37px. Body 15 (line-height 1.5). Panel heading 19 to 23. Screen title 29. Verdict total 23 on phone, 29 to 37 on desktop. Inputs 16px (prevents iOS zoom).

### Space, shape, motion

- **Spacing:** 4px grid; 8, 12, 16, 24, 32 in use. Panel padding 16. Gap between panels 16. Gutter `max(16px, env(safe-area-inset-left))`.
- **Radii:** 4 (flap tiles), 6, 10 (inputs, buttons, rail items), 14 (panels, board), 999 (pills). These are the Mock B portable radii.
- **Motion:** `--dur: 200ms`. Buttons nudge down 1px on press; expanding rows rotate a chevron. No flap-flip animation unless the user asks; if added, run it once on a value change, never on load, and drop it under `prefers-reduced-motion`.

## Components

- **Board:** a dark `--flap` panel at the top of the main task screen. A row of flap tiles (30x40px, 24px mono 700 yellow on `--flap-split`, a 1px dark line through the middle) spells the origin and destination codes with a small "to" between. Under it, a meta line (date, cabin, travelers) and any selector for the trip, styled with transparent fill and `#4a586b` border. The board shows the route, never a form.
- **Verdict:** directly under the form, in an `aria-live="polite"` region. One status pill (WAITING, NO BALANCES, NO ROUTE, COVERED, SHORT n), the big mono total, and one sentence that says what it means. Always a word, never color alone.
- **Result rows:** one line per option, collapsed by default: source and path on the left, the cost in mono on the right, a chevron. The row is a real `<button>` with `aria-expanded`. Expanded detail shows the steps (transfer this much from X to Y, book on Z) and the cents-per-point value. The best row carries a yellow BEST pill.
- **Primary button:** 44px, radius 10, `--signal` fill, `--signal-ink` text, 600 weight. One per screen. Secondary: `--panel` fill with `--control` border. Danger: `--bad` text and border.
- **Pills:** 999px radius, 12px mono 700, letter-spacing .06em, uppercase words. Variants ok, bad, neutral (panel-2 with a line border), signal.
- **Inputs:** label above (12px 600 muted), 44px tall, radius 10, `--panel-2` fill, `--control` border. Number fields are text inputs with `inputmode="numeric"` that accept commas and spaces and format on blur.
- **Account and trip cards:** a panel per item with a two-column field grid, a Remove text button, and a running total aside on desktop.
- **Matrix table:** sticky header, mono figures right-aligned, a dot marking items the user holds; below 768px each row becomes a three-line block.
- **Toast with undo:** dark `--ink` bar above the tab bar for 6 seconds with an Undo action in `--toast-act`. Used for every remove instead of a confirm. Only "Clear everything" gets an inline confirm.
- **Theme control:** a three-option segmented radio group (Auto, Light, Dark) at the top of Settings.

## Navigation and layout

- **Phone (below 768px):** bottom tab bar with 4 slots (for the planner: Plan a trip, Balances, Trips, Partners), icon above a 12px label, active tab in ink with a 3px yellow bar at its top edge. Settings is a 44px gear in the header. Each tab switches a view; nothing is one long scroll. Body bottom padding clears the bar plus safe area.
- **Tablet (768 to 1023px):** a 92px rail with icon over label, Settings at the bottom; active item gets a `--panel-2` fill and a 3px yellow bar on its left. Header gear hides.
- **Desktop (1024px and up):** a 220px rail with icon and label in a row. The main task screen splits into two columns: inputs and results on the left, a sticky summary aside on the right. Content max-width 1180px.
- Remember scroll per view; tapping the current tab scrolls to top; the hash reflects the view (avoid reserved words like `settings` as anchors inside artifact previews); Escape leaves Settings.
- Verify at 320, 390, 768, 1024 and 1280px; no horizontal scroll.

## States

- **Empty:** the verdict reads WAITING with "Enter the award price to see if your points cover it"; the Balances view with nothing in it shows one line and an Add button.
- **No balances / no route:** the verdict pill names it and the sentence says the next step (add a balance, or this program has no transfer partner you hold).
- **Error:** inline under the field or control that failed, in `--bad`, plain words, what to do. File loads that fail say so in place without clearing data.
- **Stale:** transfer ratios and bonuses carry a "Checked" date in the sources line.

## Theme switch (light, dark, auto)

- Dark tokens in `@media (prefers-color-scheme: dark) { :root:not([data-theme="light"]) {...} }` and again in `:root[data-theme="dark"] {...}`, each setting `color-scheme`.
- The choice is stored in `localStorage` under the product's own key (planner: `pointsPlanner.theme`), removed when Auto is picked, and applied by an inline script in `<head>` before the stylesheet paints.

## Do and don't

- **Do** keep the board dark in both themes; it is the anchor of the style.
- **Do** keep yellow for the one action and the best answer. If everything is yellow, nothing is.
- **Do** use uppercase mono only for short labels and pill words.
- **Don't** put form fields on the board or make the whole page dark-board styled.
- **Don't** use yellow text on white; use `--signal-text` instead.
- **Don't** animate flaps on load or loop them.
- **Don't** show more than one line per option until the user opens it.

## Reference build

`PointsPlannerV2/index.html` in the Dashboards repo. Verified by DOM tests only (jsdom) at the time of writing; see that folder's AGENTLOG for what was and was not rendered.
