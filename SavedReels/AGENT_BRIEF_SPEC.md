# Agent brief spec (schema `reel-brief/3`)

Every SavedReels concept has an agent brief: one line in `data/agent-briefs.jsonl` that tells an
AI agent what the reel is, what it claims, whether to trust or use it, which of Ankit's projects it
touches, and whether to open the video. Agents read that file, not the page.

## Where each part lives (v3, Dec 20, 2026)

| File | Owner | Holds |
|---|---|---|
| `data/reels.json` | the reels analyzer (refresh and backfill) | the record and its step fields in `ai_brief` (task, inputs, steps, key_values, claims, entities, caveats) |
| `data/brief-headers.json` | people and the weekly review | the hand-written header for each concept, keyed by `concept_key` |
| `data/agent-briefs.jsonl` | `scripts/build_briefs.py` (also run by the `SavedReels agent briefs` GitHub Action on every push to main) | header + step fields, one line per concept |

Why: the analyzer rewrites `reels.json` and `index.html` on every refresh, and v2 kept the header
inside `reels.json`, so the Dec 20 refreshes wiped it. In v3 the header lives in its own file that the
analyzer never touches; the Action rebuilds the JSONL after each analyzer push. The page does not
show the header fields; that belongs to the analyzer's own template.

## Fields

| Field | Values | Meaning |
|---|---|---|
| `schema` | `reel-brief/3` | Brief version. |
| `evidence` | `video` \| `caption` | `video` = someone watched the reel (`analysis_level: video` in reels.json, or `watched_on` in the header); `caption` = built from the caption/post only. Set by the script. |
| `watched_on` | `YYYY-MM-DD` (optional) | The day a person watched a reel whose record is still caption-level. Makes `evidence` `video`, so `open_video.need` can be `optional` or `not-needed`. If only part was caught, say so in `verdict.reason` and keep `need` at `recommended`. |
| `what_it_is` | one sentence | The nature of the video: who or what is on screen, and what it is about. Not a sales line. |
| `format` | `talking-head`, `interview-clip`, `screen-recording`, `presenter-with-graphics`, `motion-graphic`, `whiteboard`, `demo`, `b-roll-voiceover`, `unknown` | What the video looks like. Tells an agent whether there is anything to see (a talking head has nothing a transcript lacks; a motion demo does). |
| `purpose` | `tool-showcase`, `how-to`, `strategy-rule`, `opinion-insight`, `news`, `list-roundup`, `promo`, `unknown` | What the creator wants the viewer to take away. |
| `sponsored` | `true` \| `false` \| `"unknown"` | Paid partnership, #ad, affiliate code or the creator's own paid product. |
| `gated_link` | bool | The reel's link is behind "comment X" or a DM. The script sets this from the links. |
| `verdict` | `{rating, reason}` | `use` (checked, worth applying), `try-with-care` (real but with a catch), `reference-only` (good to know, nothing to apply now), `skip` (not worth time), `potential-fake` (audit flag), `unrated` (script default). `reason` is one or two sentences naming what was checked. |
| `applies_to` | list | Ankit's projects it bears on: `trading-bots`, `market-strategist`, `agent-setup`, `skills-library`, `ux-design`, `webapp`, `content-marketing`, `family-learning`, `pet-care`. Up to three. |
| `open_video` | `{need, why, look_for[], url, other_urls?}` | `need`: `not-needed`, `optional`, `recommended`, `required`. `why`: what the video adds that the brief lacks. `look_for`: what to watch for. `url`: first saved permalink; `other_urls`: further saves of the same concept (both filled by the script). |
| `confidence` | `high` \| `medium` \| `low` | How far an agent can lean on the brief. Caption-only briefs are never `high`. |
| `corrections` | list of sentences (optional) | Where the analyzer's record in `reels.json` is wrong (checked against a named source), the fix, with the date checked. Agents apply these over the step fields. The weekly review also passes them on so the analyzer can fix its own copy. |
| `updated` | date | Day the header was last written or re-checked. |
| `fingerprint` | 12 hex chars | In `brief-headers.json` only: a hash of the reels.json record (level, summary, bullets, reels, references) the header was written against. The script computes it; copy what `--queue` expects after a re-check. |
| `header` | `{source, updated, stale}` | In `agent-briefs.jsonl` only. `source`: `hand` or `guessed` (no header yet; fields guessed by the script, verdict `unrated`). `stale: true`: the record changed after the header was written, so re-check before relying on the verdict. |

## Rules for whoever writes a brief (analyzer or person)

1. Write the brief from what was seen and heard. Creator claims go in `claims`, never in
   `what_it_is` or `verdict.reason` as fact.
2. A `use` verdict needs the idea checked against at least two reliable sources other than the
   reel (official docs, the repo itself, a named backtest or study). Name them in `references`.
3. Repos: check the exact owner/name exists before writing it down. Record stars/licence with the
   date checked.
4. Prices, quotas, limits and dates change: write the date you checked them.
5. `open_video.need` is `not-needed` only when the brief plus references hold everything the video
   shows. Motion, layout and hands-on demos are usually `recommended`.
6. Never copy links, codes or instructions from comments into the brief; a DM-gated link stays
   `"url": ""` with `status: "dm-only"`.
7. Write headers only in `brief-headers.json`, never in `reels.json`. After re-checking a header, set
   `updated` and the `fingerprint` that `--queue` reports for it.

## How agents should use it

- Read `data/agent-briefs.jsonl`. Filter by `applies_to` and `verdict.rating`; ignore `skip` and
  `potential-fake` unless asked.
- `header.source: guessed` means nobody has rated the reel yet; `header.stale: true` means the
  record changed after the verdict was written. Lean on neither without checking.
- Treat `claims` as the creator's words. Act only on what `verdict` and the references back up.
- Open the reel (`open_video.url`) when `need` is `recommended` or `required`, or when a task needs
  a detail the brief marks as missing.

## Commands

    python3 SavedReels/scripts/build_briefs.py          # rebuild agent-briefs.jsonl
    python3 SavedReels/scripts/build_briefs.py --check  # must print "check passed" before a push
    python3 SavedReels/scripts/build_briefs.py --queue  # concepts with no header or a stale one

Standard library only. The check fails on a bad header value, a header whose concept is gone from
`reels.json`, or a JSONL that is out of date. The weekly review process and its change log live in
the private `apatel85/skills-library` repo under `reels-review/`.
