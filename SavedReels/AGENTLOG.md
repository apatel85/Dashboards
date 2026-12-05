# AGENTLOG — SavedReels

## 2026-12-05 — v1.2.1 — Video-level analysis: bullets + AI brief + links + references (pilot: 1 concept)

- **User request:** "When you analyze, I need you to go through the actual video itself... summarize in bullets... a section for any AI model... list any link... search to identify and list those as reference... Update the current dashboard and make changes to the future plan." (Dec 5, 2026, 16:48 ET)
- **What changed:**
  - Pilot concept `new-series-part-5-at-home` re-analyzed from the actual video (browser watch, Dec 5): 18 seconds, music only, no narration, no captions track — instructions are on-screen text. No video file URL could be extracted (Facebook suppresses right-click, no download option, DevTools did not open, curl blocked HTTP 400, oEmbed deprecated) — so there is no transcript; the analysis is the on-screen text + visuals + full caption + 18 comments.
  - New record fields (see README "Video-level analysis"): `analysis_level`, `video{duration_sec, analyzed_at, method}`, `bullets` (7, in video order), `ai_brief{task, inputs, steps, key_values, claims, entities, caveats}`, `links` (creator page live; clipper link `dm-only` — comment CLIPPERS, creator sends it by DM; no public URL, none invented), `references` (Chewy professional-groomer guide as background; the Reel's own Watch page). Clipper brand NOT identified — web search found only generic grooming guides; recorded as unnamed, not guessed.
  - Page: cards now render "In the video" bullets, a collapsed "For an AI agent — structured brief" block, "Links from the video / notes", and "References — checked on the web"; video-level cards carry a VIDEO pill and an "Analyzed from the video (18s...)" note; search now covers bullets + AI-brief task/steps/entities. Caption-level cards render exactly as before.
  - `rebuild.py` made re-runnable (idempotent lede/cutoff/footer/strategies replacements — it previously assumed v1.1.0-era text and failed on a v1.2.0 page).
  - Totals unchanged: 170 reels / 152 concepts; tabs All 149, AI 68, Finance 39, What's New 68, Consolidated 8, Potential fake 5.
- **Verification status:** builder's checks — embedded JSON == reels.json, `node --check` on page JS, page JS executed in Node (tab counts re-derived, pilot card renders all new sections, caption-only card clean, search haystack verified: '22mm'/'sling' hit the pilot only), real-Chromium boot check (served locally from 127.0.0.1: 172 cards render — 149 concept + 19 strategy + 4 verdict cards, 6 tabs, no horizontal overflow at 500/768/1280 — headless Chrome clamps the viewport to a 500px minimum, so a true 390px render was not possible here; Ankit's phone check remains the final gate). Independent verifier round 1 (Dec 5, 17:03 ET) re-derived counts and passed the data/page/rebuild, but returned DO NOT PUSH on one doc error: this entry had claimed the cron bodies carried the video-analysis pipeline when they did not. Fixed the same day — the video-analysis step was added to BOTH cron bodies (Sunday + Tuesday) and the v1.2.1 run-log entry was written — and the verifier re-ran on that fix before the push.
- **Still open:** backfill scope for the other 151 caption-level concepts (all vs newest-first batches vs new-saves-only) — Ankit's call; usage was 66% at 16:50 ET Dec 5 (reset Dec 8, 4:05 PM EST), so a full backfill must wait for the reset and run in batches under the 80% gate. Future-plan spec: `~/workspace/facebook-saved/video-analysis-spec-2026-12-05.md` (DRAFT) + WEEKLY-REFRESH.md + cron bodies updated with the video-analysis pipeline (see run log).

## 2026-12-05 — v1.2.0 — Fix the Nov 29 format defect, add 71 new saves, rebuild the page

- **User request:** "Fix it — convert the 18 and rebuild the dashboard" + "also analyze the newest saved vid and update it" (approved Dec 5, 2026, after the Nov 29 run's defect report).
- **What changed:**
  - `data/reels.json` — the 18 raw Nov 29 records converted into **15 concept records** (Micron 4→1, hand-written summaries from captions) and the **53 Dec 1–5 saves** fetched Dec 5 added as **52 new concepts** + 1 merge (sellBird Reel → existing `harvey` concept, now 3 saves, title/summary updated for the rename). Totals: **170 Reels / 152 concepts**; 0 raw records left. Newest save: Dec 5 08:00, at-home grooming Part 5 (Lexi.Luna), with a Simba note — your Oneisall LM6's longest guard is 18mm, so her 22mm leg guard isn't in your kit; the 13mm body pass is.
  - `data/seen.json` — 170 permalinks; mapper audit over all 71 Dec 5 additions: 0 mismatches between the mapper key and the stored `concept_key`.
  - `data/refresh-log.json` — Dec 5 entry appended (fetched 60, new 71, consolidated 4).
  - `index.html` — rebuilt from the data by `~/workspace/savedreels/rebuild.py`: embedded JSON identical to `data/reels.json`; What's New cutoff moved to 2026-11-24 (68 concepts); tab counts All 149, AI 68, Finance 39, What's New 68, Consolidated 8, Potential fake 5; category cards re-derived (AI 79/71, Finance 48/39, Pets & Simba 10/10, Design & Web 11/11, Other 11/10, Education & Math 7/7); Finance strategies 13→19 (Triple RSI, 80% value-area rule, 60/260 trend rule, failed balance breakout, three-loss day rule, size-for-zero); Harvey line updated to three saves.
  - `refresh.py` (in `~/workspace/facebook-saved/`, not in the repo) — **root-cause fix**: new items are now grouped by `concept_key` and written as concept records via `apply_new_items()` (excerpt summaries, max 300 chars), merging into existing concepts when the key exists; `reel_record()` removed; bootstrap uses the same merge; new rules `micron-pattern`, `level-radar-key-levels`, `design-skills-roundup-5`, and `harvey` gains `sellbird`. Verified: live `--dry-run` `fetched=100 new=0`; simulated-new test in `/tmp` (Micron repeat + brand-new caption) `new=2 consolidated=1`, Micron 4→5, 0 raw records, re-run `new=0`. Spec updated in `WEEKLY-REFRESH.md` (§3–§4, §7, §9).
  - `README.md` — counts, category table, What's New definition, merges list, v1.2.0 tab counts.
  - `rebuild.py` (local, not in the repo) — new script that re-embeds `reels.json` and refreshes version/date/cutoff/tab counts/category cards; takes `--version/--date/--prev-refresh/--cutoff` for future runs.
- **Verification status:** builder's own checks (embedded JSON == file, `node --check` on page JS, tab counts re-derived); an independent verifier re-derived counts from the primary sources before push (see commit message / parent report). Phone check by Ankit is the final gate — layout at 390px still not verified on a real device (6 tabs now wrap).
- **Still open:** the Sunday/Tuesday cron bodies still say "data-only push" — the rebuild + push of `index.html` after a run with `new > 0` is a manual step until Ankit approves adding it to the crons (proposed Dec 5, 2026).

## 2026-11-24 — v1.1.0 — SavedReels: repo audit applied — Potential fake tab, limitations stated

- **User request:** apply the Nov 24 repo audit (45 items) to the live
  dashboard — move FAKE/UNCERTAIN repos out of the main tabs, state the
  limitation on every LEGIT_LIMITED card, re-derive all counts.
- **What changed:**
  - `index.html` — new "Potential fake" tab with all 5 moved repos
    (OmniRoute, Claude Ads, Deft, AutoHedge, Jev AI / TypeSafe AI), each with
    the naming Reel(s), the Reel's claim, why it is fake/uncertain, and what
    would confirm it. The OmniRoute caution card was removed from the main
    view (its content moved to the fake tab). The AI category summary, the
    "Also in your saves" list, and the Finance strategy #09 / AI verdict #2
    cards now state the TradingAgents rebuilt-CLI limitation; verdict #1 now
    says Karpathy Skills is by multica-ai, not Karpathy; verdict #3 no longer
    calls the cybersecurity skills Anthropic's. Tab counts are computed live
    from the data as well as hardcoded.
  - `data/reels.json` — 3 concepts flagged `"audit": "potential-fake"`
    (omniroute, deft-team-skills, jev-ai); the 10-repo card no longer names
    or links AutoHedge / Claude Ads; 23 cards carry an `audit_note`
    (16 kept-repo limitations + 7 "repo not verified" notes). No Reel
    deleted — still 99 permalinks in `data/reels.json` / `data/seen.json`.
  - `repo-audit.md` + `data/repo-audit.json` — the audit itself, now also
    published in the repo so the verdicts are checkable.
  - `README.md` — counts + new Repo audit section.
  - Counts re-derived from the edited data: All 82, AI 40, Finance 15,
    What's New 17, Consolidated 7, Potential fake 5; 99 distinct Reels,
    85 concepts, 14 merged.
- **Verification status:** embedded JSON verified identical to
  `data/reels.json`; HTML parsed with no unclosed tags; page JS passes
  `node --check`; the page's own filter logic was executed in Node against
  the shipped data — tab counts 82/40/15/17/7/5, and searching OmniRoute,
  AutoHedge, Deft, Jev, or Claude Ads returns 0 in the main tabs and 1 in
  Potential fake. GitHub contents + SHAs read back after push; live URL
  fetched (see commit message / parent report for status). Phone check by
  Ankit is the final gate — layout at 390px not verified on a real device.


## 2026-11-24 — v1.0.0 — SavedReels: Facebook saved reels dashboard, consolidated + What's New

- **User request:** build and push the SavedReels GitHub Pages app from the
  Facebook saved-Reels export (99 unique Reels, Sep 28 – Nov 23, 2026).
- **What changed (new app, first release):**
  - `index.html` — static Mock B dashboard (Newsreader / Libre Franklin /
    IBM Plex Mono, #edf0f3, 1140px shell, pills, collapsed cards), tabs All /
    AI / Finance / What's New / Consolidated, search + category filter, no
    external JS. Embeds the data and keeps `data/reels.json` as the source.
  - `data/reels.json` — 85 consolidated concept entries; every one
    of the 99 Reel permalinks preserved inside its concept's `reels`
    array, with first/last seen dates, creator, summary, and repo/strategy
    links where relevant.
  - `data/seen.json` — dedupe registry: permalink → first_seen_date +
    concept_key (99 entries).
  - `README.md` — concept_key rule, categories, What's New definition,
    refresh date, data sources, privacy note.
  - Content carried over from the v1 dashboard: 8 per-category summaries,
    13 Finance strategies, AI repo verdict (Karpathy #1, TradingAgents #2,
    Browser Use #3, Find Skills #4, OmniRoute caution) plus the adopted-setup
    note (Karpathy → Hallmark → Cloudflare security-audit gate).
  - Consolidation: 14 repeat saves merged into 8 multi-save
    concepts (tradingagents x5, rea x4, omniroute x3, oracle-free-cloud,
    harvey, gex-orderflow, dont-forecast, kushal-lodha x2 each).
  - What's New: 19 Reels saved Nov 17–23, 2026 across
    19 concepts.
  - Categories re-derived from caption/transcript text (rough keyword labels
    not reused as final): AI 50, Finance
    21, Pets & Simba 7,
    Education & Math 6, Wellness
    2, Lifestyle 2,
    Design & Web 4, Other 7.
- **Verification status:** counts re-derived from `categorized.json` and
  cross-checked (99 ids + saved dates match exactly); HTML/JS syntax-checked
  locally; GitHub contents + SHAs read back after push; live URL fetched
  (see commit message / parent report for status and size). Hallmark review
  done as a checklist against the skill's pre-flight list (no centered hero,
  no three equal cards, no gradient, no emoji icons, Mock B tokens kept);
  sloplint run not performed in this sandbox. Phone check by Ankit is the
  final gate — layout at 390px not verified on a real device.
