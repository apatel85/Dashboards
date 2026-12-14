# Agent brief spec (`ai_brief`, schema `reel-brief/2`)

Every concept in `data/reels.json` carries an `ai_brief`. It tells an AI agent, in one read,
what the reel is, what it claims, whether to trust or use it, which of Ankit's projects it
touches, and whether the agent needs to open the video for more. `data/agent-briefs.jsonl`
holds the same briefs, one compact line per concept, for agents that only need the brief.

Added v1.3.0 (Dec 14, 2026). The older step-level fields (task, inputs, steps, key_values,
claims, entities, caveats) are unchanged; v2 adds the header fields below in front of them.

## Fields

| Field | Values | Meaning |
|---|---|---|
| `schema` | `reel-brief/2` | Brief version. |
| `evidence` | `video` \| `caption` | `video` = someone watched the reel (`analysis_level: video`, or `watched_on` is set); `caption` = built from the caption/post only. Set by the script. |
| `watched_on` | `YYYY-MM-DD` (optional) | The day a person watched a reel whose record is still caption-level. Makes `evidence` `video`, so `open_video.need` can be `optional` or `not-needed`. If only part was caught, say so in `verdict.reason` and keep `need` at `recommended`. |
| `what_it_is` | one sentence | The nature of the video: who or what is on screen, and what it is about. Not a sales line. |
| `format` | `talking-head`, `interview-clip`, `screen-recording`, `presenter-with-graphics`, `motion-graphic`, `whiteboard`, `demo`, `b-roll-voiceover`, `unknown` | What the video looks like. Tells an agent whether there is anything to see (a talking head has nothing a transcript lacks; a motion demo does). |
| `purpose` | `tool-showcase`, `how-to`, `strategy-rule`, `opinion-insight`, `news`, `list-roundup`, `promo`, `unknown` | What the creator wants the viewer to take away. |
| `sponsored` | `true` \| `false` \| `"unknown"` | Paid partnership, #ad, affiliate code or the creator's own paid product. |
| `gated_link` | bool | The reel's link is behind "comment X" or a DM. The script sets this from the links. |
| `verdict` | `{rating, reason}` | `use` (checked, worth applying), `try-with-care` (real but with a catch), `reference-only` (good to know, nothing to apply now), `skip` (not worth time), `potential-fake` (audit flag), `unrated` (script default). `reason` is one or two sentences naming what was checked. |
| `applies_to` | list | Ankit's projects it bears on: `trading-bots`, `market-strategist`, `agent-setup`, `skills-library`, `ux-design`, `webapp`, `content-marketing`, `family-learning`, `pet-care`. Up to three. |
| `open_video` | `{need, why, look_for[], url, other_urls?}` | `need`: `not-needed`, `optional`, `recommended`, `required`. `why`: what the video adds that the brief lacks. `look_for`: what to watch for. `url`: first saved permalink; `other_urls`: further saves of the same concept. |
| `confidence` | `high` \| `medium` \| `low` | How far an agent can lean on the brief. Caption-only briefs are never `high`. |
| `updated` | date | Last time a person or the analyzer wrote the brief. |
| `auto` | bool | `true` = header fields were guessed by `scripts/build_briefs.py` and get recomputed on every run. Set `false` once a person or the analyzer writes them; the script then never touches them. |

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
7. When you upgrade a caption-level concept to video-level, rewrite the header fields and set
   `auto: false`.

## How agents should use it

- Read `agent-briefs.jsonl` (or `ai_brief` in `reels.json`) first. Filter by `applies_to` and
  `verdict.rating`; ignore `skip` and `potential-fake` unless asked.
- Treat `claims` as the creator's words. Act only on what `verdict` and `references` back up.
- Open the reel (`open_video.url`) when `need` is `recommended` or `required`, or when a task needs
  a detail the brief marks as missing. Caption-level briefs (`evidence: caption`) have not been
  watched by anyone.

## Keeping it in sync

After any change to `data/reels.json` (refresh, backfill, edit), run:

    python3 SavedReels/scripts/build_briefs.py          # fills missing briefs, rewrites agent-briefs.jsonl, syncs index.html
    python3 SavedReels/scripts/build_briefs.py --check  # must print "check passed" before a push

The script uses only the Python standard library. It keeps hand-written fields, recomputes guessed
ones while `auto` is true, and fails the check if any brief is missing a field, has a bad value,
or if `index.html`, `reels.json` and `agent-briefs.jsonl` disagree.
