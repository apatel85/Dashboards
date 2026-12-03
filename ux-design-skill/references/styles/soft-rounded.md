# Style: Soft rounded

A build-ready spec for the Soft rounded style. Saved 2026-12-02 from the Points Planner style study (Ankit picked it as a style to keep for future products). Use it only after the user has picked this style under SKILL.md section 2; it never replaces a product's own brand tokens (see `product-profiles.md`).

## When to use it

- **Fits:** household, pet-care, health-habit, family and coaching apps; anything used one-handed on a phone or tablet, glanced at between other tasks, by non-technical people.
- **Avoid for:** dense comparison work (trading screens, ledgers, admin tables). It shows fewer numbers per screen, so the user scrolls more to compare.
- **Direction line to state up front:** "Calm, friendly and touch-first: one big card says what to do next, everything else is a tap away."
- **Three settings:** sections vary little (same card language throughout, sizes change by importance); motion is low (one press response and one expand animation); density is low (one primary card per screen on phone).

## Tokens

Define every value below as a CSS custom property on `:root` (light) and redefine it for dark, following the theme rule at the end. Never hardcode a hex in a component.

### Color, light

| Token | Value | Role | Contrast |
|---|---|---|---|
| `--bg` | `#edf3fa` | page ground (soft sky) | |
| `--surface` | `#ffffff` | cards, tab bar, sheets | |
| `--surface-2` | `#f4f8fc` | inputs, nested panels | |
| `--ink` | `#1c2938` | body text, headings | 13.2:1 on bg, 14.8:1 on surface |
| `--muted` | `#4e5f72` | secondary text, labels | 5.9:1 on bg, 6.6:1 on surface |
| `--line` | `#dbe5f0` | decorative dividers only | 1.3:1, never a control edge |
| `--control` | `#6b7e94` | input, checkbox and outline-button borders | 3.7:1 on bg, 4.2:1 on surface |
| `--primary` | `#2f6fbf` | the one primary button fill, active tab | white text on it 5.1:1 |
| `--on-primary` | `#ffffff` | text on primary | |
| `--primary-tint` | `#e1ecfa` | active tab halo, selected chip | |
| `--primary-text` | `#255ea6` | links, text-only actions | 6.5:1 on surface, 5.4:1 on tint |
| `--success` / `--success-tint` | `#1b6a43` / `#e3f4ea` | "Covered", "Done" pills | 5.8:1 |
| `--danger` / `--danger-tint` | `#a3412c` / `#fbe9e4` | errors, "Short" pills, destructive | 5.3:1 |
| `--warning` / `--warning-tint` | `#7d5200` / `#fdf1d8` | "Due soon", stale data | 6.1:1 |
| `--focus` | `#2f6fbf` | focus ring, 3px, 2px offset | 4.5:1 on bg |

### Color, dark

| Token | Value | Contrast |
|---|---|---|
| `--bg` | `#101823` | |
| `--surface` | `#182231` | |
| `--surface-2` | `#1f2b3d` | |
| `--ink` | `#e8eef5` | 15.3:1 on bg, 13.7:1 on surface |
| `--muted` | `#a5b3c4` | 8.4:1 on bg, 7.5:1 on surface |
| `--line` | `#2a384b` | decorative |
| `--control` | `#6d7f96` | 4.4:1 on bg, 3.9:1 on surface |
| `--primary` | `#6ea8ef` | dark text on it 7.4:1 |
| `--on-primary` | `#0d1520` | |
| `--primary-tint` | `#1d3350` | |
| `--primary-text` | `#8dbcf4` | 8.1:1 on surface |
| `--success` / tint | `#6fd3a0` / `#183627` | 7.2:1 |
| `--danger` / tint | `#f4a08e` / `#3d211b` | 7.2:1 |
| `--warning` / tint | `#f2c56b` / `#3a2e14` | 8.2:1 |
| `--focus` | `#8dbcf4` | 9.0:1 on bg |

Brand colors from a product profile replace `--primary`, `--primary-tint` and `--primary-text` only. Recheck white or dark text on the new primary (4.5:1) before use. Semantic colors stay as above.

### Type

- **Display:** Nunito 800 for screen titles and the big number on the main card; 700 for card titles.
- **Body:** Nunito Sans 400 and 600 for copy, labels and buttons.
- **Data:** DM Mono 500 with `font-variant-numeric: tabular-nums` for balances, counts, dates in lists, countdowns.
- Load from Google Fonts with fallbacks: `"Nunito", "Segoe UI Rounded", system-ui, sans-serif`; `"Nunito Sans", system-ui, sans-serif`; `"DM Mono", ui-monospace, monospace`.
- **Scale, ratio 1.25, base 16px:** 13, 16, 20, 25, 31, 39px. Body 16 (line-height 1.5). Card title 20. Screen title 25 on phone, 31 on tablet and desktop. Hero number 31 on phone, 39 on desktop. Captions and pill text 13, never smaller.
- Sizes are fixed px; the layout reflows, the type does not scale with width.

### Space, shape, motion, elevation

- **Spacing:** 4px grid, steps 4, 8, 12, 16, 20, 24, 32, 40. Card padding 16 (phone), 20 (tablet and up). Gap between cards 12. Screen gutter `max(16px, env(safe-area-inset-left))` and the right equivalent.
- **Radii:** 10 (inputs, small buttons), 16 (nested panels, list rows), 22 (cards, sheets, tab bar top corners), 999 (pills, primary buttons, chips).
- **Motion:** one duration token `--dur: 220ms` with `cubic-bezier(.2,.8,.2,1)`. Press: scale to .98 for 100ms. Expand: height and opacity, 220ms. Sheet: slides up 300ms. Nothing animates on page load. `prefers-reduced-motion` removes all of it.
- **Elevation:** cards have no shadow in dark; in light at most `0 1px 2px rgba(28,41,56,.06)`. Separation comes from the soft ground behind white cards, not from shadows. Never give every card the same heavy shadow.

## Components

- **Bottom tab bar (phone):** `--surface`, top corners 22px, 3 to 5 slots, icon 24px above a 12px label (13px when four or fewer slots). Height 64px plus the bottom safe area. Active slot: icon sits in a 56×32px `--primary-tint` pill and the icon and label turn `--primary-text`. Labels are always visible.
- **Rail (tablet and desktop):** same items and order. Tablet: 96px wide, icon over label. Desktop: 240px, icon and label in a row, 48px tall, active row gets the tint pill across the full width.
- **Hero card:** the one card that answers the screen's job. Title row (card title plus a status pill on the right), big number in Nunito 800, one plain sentence under it, an optional progress bar (10px tall, pill radius, track `--surface-2`, fill `--primary`), and one primary button at the bottom.
- **Primary button:** full width on phone, 52px tall, pill radius, `--primary` fill, 16px Nunito Sans 700. One per screen (Von Restorff). Label says what happens ("Show me the steps", not "Continue").
- **Secondary button:** 48px, pill radius, `--surface` fill, 1px `--control` border, `--ink` text.
- **Mini cards:** two across on phone for supporting facts (label 13px muted, value 20px DM Mono, one line of context). Never three or four equal cards in a row.
- **List row:** 56px minimum, 16px radius when standing alone or a divider (`--line`) when grouped in a card. Leading 40px icon circle in `--primary-tint`, title and subtitle, trailing value or chevron.
- **Status pill:** 999px radius, 13px 700 text, 4px 11px padding, tint background with its matching text color, always with a word ("Covered"), optionally a 14px icon. Color is never the only signal.
- **Inputs:** label above (13px, 600, `--muted`), 48px tall, radius 10, `--surface-2` fill, 1px `--control` border, 16px text (prevents iOS zoom). Number fields accept commas and spaces and format on blur. Error text under the field in `--danger` with an icon.
- **Sheet:** for add and edit flows on phone, slides up from the bottom with a grab handle, radius 22 on top, a visible Cancel and a primary Save at the bottom. On desktop the same content opens as a centered 480px dialog.
- **Toast with undo:** dark `--ink` pill above the tab bar, 6 seconds, Undo action in a light tint. Use it instead of a confirmation for any reversible delete.

## Layout by breakpoint

- **Phone (below 768px):** one column. Screen title, the hero card, then supporting cards, then lists. Primary action inside the hero card or pinned in the bottom third. Bottom tab bar. Body bottom padding clears the bar plus safe area.
- **Tablet (768 to 1023px):** 96px rail on the left. Two columns where content fits: hero card left (min 340px), supporting cards and lists right. Sheets become side panels 400px wide.
- **Desktop (1024px and up):** 240px rail. Content max-width 1120px. Hero plus supporting column on the left (380px), main list or detail on the right. Never stretch a single card across the full width.
- Verify at 320, 390, 768, 1024 and 1280px; no horizontal scroll on the body.

## States

- **Empty:** a friendly 64px icon in a tint circle, one bold line saying what will appear, one sentence on how, and a primary button that starts it ("Add your first program").
- **Loading:** skeleton cards in `--surface-2` with the real card shapes, after 400ms; a pressed button shows a spinner inside it within 100ms.
- **Error:** a card in `--danger-tint` with an icon, what happened, that nothing was lost, and the next action as a button.
- **Stale data:** a `--warning` pill "Updated 3 days ago" beside the number; never show old numbers as current.
- **Success moment:** the hero card's pill flips to the success color with a short check animation (once), and the sentence says what changed.

## Theme switch (light, dark, auto)

- Tokens: light on bare `:root`; dark in `@media (prefers-color-scheme: dark) { :root:not([data-theme="light"]) {...} }` and again in `:root[data-theme="dark"] {...}`, each also setting `color-scheme`.
- Control: a three-option segmented radio group (Auto, Light, Dark) in Settings, 44px tall, keyboard operable with arrow keys. Auto removes `data-theme` and follows the device.
- Store the choice in `localStorage` (wrapped in try/catch) and apply it in an inline script in `<head>` before first paint, so there is no flash.

## Accessibility checklist for this style

- Targets 44px minimum; this style defaults to 48 to 52px.
- Focus ring 3px `--focus` with 2px offset, never hidden by the tab bar (add `scroll-padding-bottom` equal to the bar height).
- Every icon-only control has `aria-label`; tab icons always carry a visible label.
- Contrast figures above were computed for these exact values. Recompute after any brand swap.

## Do and don't

- **Do** let one card per screen carry the answer and the next step.
- **Do** keep the soft ground visible around cards; it is what makes the style feel calm.
- **Do** use plain words beside every product term on first use.
- **Don't** put more than one primary button on a screen.
- **Don't** use pastel text on pastel tints; status text always uses the dark semantic color on its tint.
- **Don't** add gradients, glass blur or bouncy spring animations. Soft means rounded and calm, not decorated.
- **Don't** use emoji as icons; use 24px stroke icons at 1.8px.

## Reference build

The phone mockup "3. Soft rounded" in the Points Planner style study (claude.ai artifact, private to Ankit) shows a hero card with a status pill, a big number, a progress bar, a pill button, two mini cards and the tab bar with the tint halo.
