# Style: Swiss grid

A build-ready spec for the Swiss grid style (International Typographic Style). Saved 2026-12-02 from the Points Planner style study (Ankit picked it as a style to keep for future products). Use it only after the user has picked this style under SKILL.md section 2; it never replaces a product's own brand tokens (see `product-profiles.md`).

## When to use it

- **Fits:** calculators, planners, reports, finance and analytics screens, portfolios, any product whose job is "give me the number, then the ranked options".
- **Avoid for:** playful consumer apps, kids and family products, or when the brief asks for warmth. It can feel strict and cold.
- **Direction line to state up front:** "Answer first: one huge number on a strict grid, ranked evidence below, a single red mark for what matters."
- **Three settings:** sections vary strongly in scale (one oversized number, then small, even rows); motion is near zero (state changes only); density is medium-high (tight rows, generous outer margins).

## Why this style overrides two Mock B defaults

Mock B's rounded radii and pill system are replaced here, as SKILL.md allows when the brief gives a stated reason: the Swiss style is defined by square edges and ruled lines. Status items are still one component per concept, drawn as square tags. Everything else in SKILL.md (three type roles, breakpoints, states, accessibility) still applies.

## Tokens

### Color, light

| Token | Value | Role | Contrast |
|---|---|---|---|
| `--paper` | `#f8f7f3` | page ground (warm white, not cream) | |
| `--surface` | `#ffffff` | input fields, raised sheets | |
| `--surface-2` | `#efede6` | table header band, hover row | |
| `--ink` | `#111111` | text, structural rules | 17.6:1 on paper |
| `--muted` | `#555555` | captions, secondary text | 7.0:1 on paper |
| `--line` | `#d7d5cf` | hairline row dividers (decorative) | 1.4:1 |
| `--rule` | `#111111` | 2px structural rules (header, section starts) | |
| `--control` | `#767676` | input and checkbox borders | 4.2:1 on paper, 4.5:1 on surface |
| `--accent` | `#d52b1e` | Swiss red: the one emphasis mark, primary button fill | white text on it 5.0:1 |
| `--on-accent` | `#ffffff` | | |
| `--accent-text` | `#b8231a` | red text on paper (links, key figure suffix) | 5.9:1 |
| `--accent-tint` | `#fbe4e1` | selected row band | |
| `--success` / tint | `#1e6b3a` / `#e3f1e7` | positive status | 5.6:1 |
| `--error` / tint | `#8f1d14` / `#f7e1de` | errors | 7.1:1 |
| `--warning` / tint | `#7a5200` / `#f6ecd6` | stale, caution | 5.9:1 |
| `--focus` | `#1f4fd1` | focus ring (blue, so it never reads as the red accent) | 6.3:1 |

### Color, dark

| Token | Value | Contrast |
|---|---|---|
| `--paper` | `#121212` | |
| `--surface` | `#1a1a1a` | |
| `--surface-2` | `#232323` | |
| `--ink` / `--rule` | `#f2f1ed` | 16.6:1 on paper |
| `--muted` | `#b3b1aa` | 8.7:1 |
| `--line` | `#34332f` | decorative |
| `--control` | `#8a8880` | 5.3:1 on paper |
| `--accent` | `#ff5a4a` | dark text on it 6.1:1 |
| `--on-accent` | `#121212` | |
| `--accent-text` | `#ff7a6c` | 6.8:1 on surface |
| `--accent-tint` | `#3a1915` | |
| `--success` / tint | `#6ccf8e` / `#16301f` | 7.4:1 |
| `--error` / tint | `#ff9b8f` / `#3a1a16` | 7.7:1 |
| `--warning` / tint | `#f0c062` / `#33290f` | 8.5:1 |
| `--focus` | `#8fb0ff` | 8.8:1 |

The red accent and the error color are separate tokens. An error is never shown by red alone: it always carries a "!" icon and a word ("Error", "Short"). A product brand color replaces `--accent`, `--accent-text` and `--accent-tint` only; keep it to one saturated hue.

### Type

- **Display:** Archivo 800 for the hero number and screen title; letter-spacing -0.04em at 48px and up, -0.02em at 27 to 36px.
- **Body:** Public Sans 400 and 600 for copy, labels and buttons.
- **Data:** IBM Plex Mono 500 and 700, `tabular-nums`, for table figures, indices, codes and dates.
- Fallbacks: `"Archivo", "Helvetica Neue", Arial, sans-serif`; `"Public Sans", system-ui, sans-serif`; `"IBM Plex Mono", ui-monospace, monospace`.
- **Scale, ratio 1.333, base 15px:** 11, 15, 20, 27, 36, 48, 64px. Body 15 (line-height 1.45). Row title 15/600. Section head 20/800. Screen title 27. Hero number 48 on phone (64 on tablet and up) with its unit as a 15px superscript in 700.
- Left-aligned everywhere. Ragged right, never justified. Never centered except numerals inside a fixed-width cell.

### Grid, space, shape, motion

- **Baseline:** 4px. All vertical spacing in multiples of 4.
- **Columns:** phone 6 columns, 8px gutters, 16px outer margin (`max(16px, safe-area)`); tablet 8 columns, 16px gutters, 32px margin; desktop 12 columns, 24px gutters, 48px margin, content max-width 1200px. Everything snaps to column edges; text blocks span 4 of 6, 5 of 8 or 7 of 12 columns to keep 45 to 75 characters.
- **Spacing steps:** 4, 8, 12, 16, 24, 32, 48, 64. Section starts get 32 above (48 on desktop).
- **Shape:** radius 0 for structure, tables, cards and buttons; 2px only on input fields. Circles are allowed for one marker per screen (the red dot).
- **Rules:** 2px `--rule` under the header and above each major section; 1px `--line` between rows. No boxes around sections: rules and white space do the grouping.
- **Motion:** one token `--dur: 150ms ease`, used only for color and the open state of an expanding row. No entrances, no scaling, no parallax. `prefers-reduced-motion` removes the rest.
- **Elevation:** none. No shadows anywhere.

## Components

- **Header bar:** two-column grid inside the screen margin: screen title (Archivo 800, 20px on phone) left, context (route, date range, account) right-aligned in muted 13px. A 2px rule under it.
- **Hero figure:** a 6-column block. Caption above (11px, muted, sentence case, no tracking), the number in Archivo 800 at 48 or 64px, the unit as a superscript, then one 15px sentence spanning 4 columns that says what the number means. A single 28px red circle may sit at the far right of the block as the screen's one emphasis mark.
- **Ranked list:** rows of `24px index | title and subtitle | right-aligned figure`. Index in Plex Mono 11px muted (01, 02, 03, only when the order is a real ranking). Title 15/600, subtitle 13 muted. Figure in Plex Mono 700. 1px `--line` between rows, 2px `--rule` above the first. Minimum row height 48px. The best row may carry an `--accent-tint` band.
- **Data table (tablet and desktop):** header band `--surface-2`, 11px Plex Mono labels in sentence case, numbers right-aligned, text left-aligned, no vertical lines. Below 768px each row becomes a ranked-list row with the extra columns as label and value pairs under the title.
- **Primary button:** rectangular, 48px tall, `--accent` fill, `--on-accent` text, 15px Public Sans 600. One per screen. Secondary button: transparent with a 1px `--ink` border. Text button: `--accent-text`, underlined on hover and focus.
- **Status tag:** square, 2px padding vertical, 6px horizontal, 11px Plex Mono 700, tint background with its semantic text color, always a word. No pills.
- **Inputs:** label above in 13px 600, 48px tall, 2px radius, 1px `--control` border, `--surface` fill, 16px text. Numbers right-aligned in Plex Mono, accept commas, format on blur. Error under the field with "!" icon in `--error`.
- **Footer facts:** a two-column block of small caption plus 20px Archivo 800 figure (for example "Taxes $100 | Cash fare $2,400"), separated from the list by a 1px line.
- **Tab bar (phone):** `--paper` with a 2px `--rule` on top. Items text-first: 20px stroke icon above a 12px label. Active item: label in 800 weight and a 3px `--accent` bar on top of the item. Rail on tablet and desktop: the same items as a left column of text links, 15px, active item with a 3px red bar on its left.

## Layout by breakpoint

- **Phone (below 768px):** header, hero figure, ranked list, footer facts, tab bar. One column on the 6-column grid. The answer is always visible without scrolling at 390x700.
- **Tablet (768 to 1023px):** labeled rail. Hero figure spans 5 of 8 columns with inputs or context in the other 3. Lists become tables when four or more columns fit.
- **Desktop (1024px and up):** rail plus 12 columns. Inputs in columns 1 to 4, hero figure and ranked table in 5 to 12. Generous margins; do not fill the width for its own sake.
- Verify at 320, 390, 768, 1024 and 1280px; no horizontal scroll on the body (wide tables scroll inside their own container).

## States

- **Empty:** the hero figure shows a placeholder "0" in `--muted` with the caption "Enter a price to see the answer", and the list area shows one line of instruction. No illustrations.
- **Loading:** the figure area shows a 48px-tall `--surface-2` bar of the figure's width; rows show 1px-ruled skeleton rows, after 400ms.
- **Error:** a full-width band in `--error-tint` with "!" icon, what happened, that nothing was lost, and the next action as a text button.
- **Stale:** a `--warning` tag "Checked 2 Dec" beside the source line; the figure keeps its value but gains the tag.
- **Success:** the hero caption changes to the result ("Covered") with the success tag; no animation beyond a 150ms color change.

## Theme switch (light, dark, auto)

Same mechanism as every product (see SKILL.md color scheme): tokens on bare `:root`, dark under `prefers-color-scheme` guarded by `:root:not([data-theme="light"])` and again under `:root[data-theme="dark"]`; a three-option segmented control (Auto, Light, Dark) in Settings, square-cornered in this style, 44px tall; choice stored in `localStorage` and applied by an inline head script before paint.

## Accessibility checklist for this style

- Targets 44px minimum even though rows look tight; give rows 48px height rather than shrinking padding.
- The blue focus ring keeps focus distinct from the red accent.
- Never rely on the red dot or a red figure alone; pair with a word.
- Big negative letter-spacing only at 27px and up; body text stays at normal spacing.

## Do and don't

- **Do** put the answer in one oversized number and let everything else be small and even.
- **Do** align every edge to a column; misalignment is the most visible failure in this style.
- **Do** use rules and white space for grouping instead of boxes and shadows.
- **Don't** use more than one accent color or more than one red element competing on a screen.
- **Don't** add rounded cards, gradients, drop shadows or decorative illustrations.
- **Don't** center text blocks or justify paragraphs.
- **Don't** number rows unless the order is a real ranking or sequence.

## Reference build

The phone mockup "4. Swiss grid" in the Points Planner style study (claude.ai artifact, private to Ankit) shows the header bar, a 58px hero figure with a superscript unit and red dot, a ranked list with mono indices, footer facts and the tab bar with the red top bar.
