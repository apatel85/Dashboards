# AGENTLOG — SavedReels

## 2026-12-13 — v1.2.7 — Weekly refresh: 28 new reels, all video-level

- **User request:** scheduled Sunday 09:00 ET weekly refresh (cron `saved-reels-weekly-refresh`).
- **What changed:**
  - Refresh run exit 0: fetched=100, new=28, consolidated=3 (mapper). Totals 175→203 reels, 157→185 concepts; video-level 26→54; caption-level remaining 131.
  - The mapper's 3 consolidations were keyword false positives and were split back out before pushing, so the true consolidation count is 0 and all 28 are new concepts: the two order-flow reels are not GEX (Adam Grimes tape deception; Scott Pulcini iceberg hidden orders — `gex-orderflow` back to its 2 original saves), and the reel keyed `rea` is BLA, the anti-reverse-engineering trap that targets REA (`rea` back to 4 saves).
  - All 28 analyzed at video level: one batched browser watch of all 28 reels (Dec 13, 08:58–09:45 ET, signed-out), `post read` + `post comments read` per reel (27/28 — the 3-free-AI-indicators reel's post read 404s but it played in the watch; creator/date unknown on that card), transcripts cross-checked, web-verified references. Highlights: DeepSeek Harness star record real but "free and unlimited" contradicted (API billed); ECC counts already stale (72 agents/328 skills/~322k stars vs reel's 64/261/250k); Google Gmail MCP mandate confirmed for Feb 1, 2027 with nuances; Claude for Open Source / Ultra confirmed with a 10,000-recipient cap; PyneCore counts confirmed but the caption's GitHub credit unverified (corpus appears under pine2pyne); FuzzyFix Nova unverified from any primary source.
  - Category fixes from mapper labels: icons and cheap-vs-premium motion and A2UI → Design & Web; % trick → Education & Math; Grok Bot levels and DeepSeek Harness → AI; grooming step 6 → Pets & Simba (was "Pets / Simba", which the category card would have missed).
  - What's New cutoff moved to Dec 6, 2026 (previous refresh; the Dec 11 eyebrow date was backfill batch 4, which added no reels) — What's New = the 28 new concepts. Tabs: All 182, AI 79, Finance 56, What's New 28, Consolidated 8, Potential fake 5.
  - `rebuild.py` category summaries updated with Dec 13 lines and current counts (Finance 65 saves, Pets 11, Education 8, Design 14).
- **Verification status:** builder's checks — embedded JSON == reels.json, `node --check` on page JS, 0 raw records, every video-level record carries bullets + ai_brief, seen.json bijection (203 permalinks exactly once each, concept_keys match owners), boot-check ALL PASS at 1280/768/500 (205 cards, 54 video sections, tabs re-derived, no overflow, gate tag present; playwright-core resolved via NODE_PATH from dealfinder-p3/verify). Independent verifier round 1: DO NOT PUSH on one defect — hero lede + stat tiles still showed the Nov 24 snapshot (99 reels / 85 concepts / 14 merged / 17 new), stale since then because rebuild.py never maintained that block. Fixed in rebuild.py (hero + tiles now derived from data every rebuild, asserted) and rebuilt: 203 / 185 / 182 main / 18 merged / 28 new. Narrow re-verification: PASS. Push only after PASS.
- **Still open:** backfill continues (131 caption-level concepts left) in batches of 5, newest first, stopping at 80% weekly usage. Phone check by Ankit is the final gate.

## 2026-12-11 — v1.2.6 — Backfill batch 4: 5 more concepts analyzed from the video

- **User request:** backfill, newest first in small batches, stop at 80% of the weekly Muse plan limit (approved Dec 5, 2026, 17:37 ET; batch 4 approved Dec 11, 2026, 21:52 ET after the Dec 8 reset). Batch 4 = the next 5 newest caption-level concepts (all saved Dec 2). Usage at batch start: 32%.
- **What changed:**
  - 5 concepts upgraded from caption-level to video-level (one browser watch of all 5 reels, Dec 11, 21:53–22:04 ET, on the device browser; `post read` + `post comments read` per reel; web-verified references; transcripts cross-checked against the watch where returned):
    - `4-free-tools-every-trader-should` (Stock Swing Alerts, published Sep 10, 2026, ~50s): TradingView / FinViz / Trading Economics / SectorSPDRs over screen recordings, presenter talking to camera. No captions and no Facebook transcript, and the watch could not hear audio — narration not transcribed, recorded as such. The bonus screen shown is Barchart, not the Benzinga Pro the caption names. A commenter's "tradingview not free anymore" is wrong (Basic still free, capped at 1 chart / 2 indicators / 3 alerts — verified Dec 11); creator posted no links despite requests.
    - `your-layout-isn-t-ugly-your` (Design Motion, Dec 2, ~48s): five spacing rules with numbers — one scale (4/8/16/24/32/48), group with space, three values per screen (8/16/32), padding follows type, 8px grid check — over mock UIs with red measurements correcting to teal. Narration from Facebook's `video_transcript`. The caption's $59 sale ended Nov 30, before the Dec 2 post; designmotionhq.com lists $79 (checked Dec 11). Narration says 32px between sections, the demo card corrects to section 16px — both recorded.
    - `tdd-footprint-chart-elite-a-propietary` (Tactical Data Desk, LLC, Dec 2, ~25s): cumulative volume delta at the top of the bar flips positive→negative (-34 to -129 on rising volume) with a sell imbalance at the same time — the creator's seller-control read, no backtest shown. License link is public in the caption (tacticaldatadesk.com/footprint-elite, verified live). Pricing recorded: Footprint System 4 tools $79/month; Elite + Quick Limit lifetime $299; needs NT8 + futures feed + ATM, ships locked to Sim.
    - `claude-code-builds-for-desktop-this` (Design Motion, Oct 22, ~18s): UX Engine 2.3 mobile rules as on-screen callouts — tables turn into cards, no zoom when you type, buttons your thumb can hit, nothing hidden under the home bar. No captions and no transcript, watch could not hear audio — narration/music unverified, recorded as such (never claimed silent). Current version is 2.4 at $79 (site, Dec 11).
    - `comment-boardui-and-i-ll-send` (Griffin Wooldridge, Dec 1, ~30s): BoardUI split-screen demo; hero on screen lists 105 unique components, 19 data charts, 10 Pro templates. Identified as boardui.com (React + Tailwind v4, free MIT components, free MCP server, shadcn registry) — claims verified; link DM-only in the reel. Pro price is regional for the same tier ($179, or €149 in the EU) — recorded as such.
  - Durations are estimates — the signed-out Reels player shows no duration; recorded as such in each record's `video.method`.
  - Real publish dates recorded on all 5 records (`published_known: true` — Sep 10, Dec 2, Dec 2, Oct 22, Dec 1, 2026) from `post read`; creators updated from "Unknown — see reel".
  - Totals unchanged: 175 reels / 157 concepts; video-level 21→26, caption-level remaining 136→131; tabs unchanged (All 154, AI 68, Finance 44, What's New 6, Consolidated 8, Potential fake 5).
- **Verification status:** builder's checks — embedded JSON == reels.json, `node --check` on page JS, 0 raw records, every video-level record carries bullets + ai_brief, seen.json bijection (175 permalinks exactly once each), boot-check at 1280/768/500. Independent verifier round 1: DO NOT PUSH on three defects — (1) README still said "Twenty-one concepts" above the 26-key list, (2) the BoardUI card still carried its Dec 5 "Repo not verified" audit note, contradicting the new verified record, (3) the TDD $299 lifetime price was stated without a live citation. All three fixed (README count corrected; audit note replaced with the verified identification; Whop product page fetched live Dec 11 — "$299 one time, lifetime license for both tools" — and added as a reference), plus the round's minor notes: BoardUI Pro price reframed as regional ($179 / €149 EU, same tier), the conflicting ~679-star figure dropped, Pro templates dated (10 in the reel, 20 on the site now). Rebuilt and sent for narrow re-verification. Push only on PASS.
- **Still open:** backfill continues (131 caption-level concepts left) in batches of 5, newest first, stopping at 80% weekly usage. Phone check by Ankit is the final gate — layout at 390px still not verified on a real device.

## 2026-12-06 — v1.2.5 — Weekly refresh: 5 new reels, all video-level

- **User request:** scheduled Sunday 09:00 ET weekly refresh (cron `saved-reels-weekly-refresh`).
- **What changed:**
  - Refresh run exit 0: fetched=100, new=5, consolidated=0. Totals 170→175 reels, 152→157 concepts; video-level 16→21.
  - 5 new concepts, all Finance, all analyzed at video level (one browser watch of all 5 reels, Dec 6, 09:00–09:21 ET; `post read` + `post comments read` per reel; web-verified references; transcripts cross-checked against the watch):
    - `he-made-1-75m-trading-news` (Chart Fanatics, published Nov 9, ~30s): the expected-news reversion — news at 8:30 moves futures via fair price; ~90% of outcomes land close to forecast (creator's figure), so fade the first candle when the outcome matches forecast. The $1.75M profit is the creator's claim. WhatsApp channel link from the comments recorded (unverifiable).
    - `537m-trader-i-made-all-my` (Titans Of Tomorrow, Nov 14, ~30s): Neil Azous sells at 70% of target and leaves the last 30% for the gurus; a 3-month option hitting target in month 1 gets sold. Baruch quote widely attributed (original source unconfirmed — noted on the card).
    - `market-wizard-the-cardinal-sin-of` (Titans Of Tomorrow, Nov 30, ~30s): Minervini — not cutting losses is the cardinal sin; "You do not manage money in hindsight." Championship record verified (1997 +155%, 2021 +334.8%).
    - `the-co-founder-of-thinkorswim-and` (Titans Of Tomorrow, Dec 3, ~110s): Sosnoff — traders blow up because they trade too big; $2k vs $20M accounts behave the same; patterns are "lines on a graph". Category fixed Other→Finance (mapper miss). Kept separate from `tom-sosnoff-never-use-a-stop` (different lesson, same person).
    - `1b-quant-trader-the-best-investors` (Titans Of Tomorrow, Dec 4, ~28s): Narang — the best quants are disproportionately the best investors; Renaissance Medallion ~$9B, 5% + 44% fees, ~35%/yr after fees for 35 years (his figures; published sources put net ~38–39% — noted). Kept separate from `a-quant-who-trades-over-a` (60/260 rule, different reel).
  - Durations are estimates — the signed-out Reels player shows no duration; recorded as such in each record's `video.method`. No saved Facebook login exists for the browser watch (login agent: no saved login signs in to facebook.com); the reels still played after dismissing the sign-in dialog.
  - Real publish dates recorded on all 5 records (`published_known: true` — Nov 9, Nov 14, Nov 30, Dec 3, Dec 4, 2026) from `post read`.
  - Totals: 175 reels / 157 concepts; video-level 16→21; tabs All 154, AI 68, Finance 44, What's New 6, Consolidated 8, Potential fake 5. What's New 6 = the 5 new concepts plus the Dec 5 grooming pilot (saved Dec 5, still inside the cutoff window).
  - `boot-check.js` fixed: the 172-card expectation was hardcoded from v1.2.4 and failed on the 5 new cards; it now derives the expected card count from the data (main-tab concepts + static cards counted from the HTML before the JSON block). `rebuild.py` Finance category summary updated (48→53 saves, plus a Dec 6 line).
- **Verification status:** builder's checks — embedded JSON == reels.json, `node --check` on page JS, 0 raw records, every video-level record carries bullets + ai_brief, seen.json bijection (175 permalinks exactly once each), boot-check ALL PASS at 1280/768/500 (177 cards, 21 video sections, tabs re-derived, no overflow, gate tag present). Independent verifier: pending — push only on PASS.
- **Still open:** backfill continues (136 caption-level concepts left) in batches of 5, newest first, stopping at 80% weekly usage. Phone check by Ankit is the final gate — layout at 390px still not verified on a real device.

## 2026-12-05 — v1.2.4 — Backfill batch 3: 5 more concepts analyzed from the video

- **User request:** backfill, newest first in small batches, stop at 80% of the weekly Muse plan limit (Dec 5, 2026, 17:37 ET). Batch 3 = the next 5 newest caption-level concepts (Dec 2–3 saves). Usage at batch start: 72%.
- **What changed:**
  - 5 concepts upgraded from caption-level to video-level (one browser watch of all 5 reels, Dec 5, 19:30–19:50 ET, on the device browser; `post read` + `post comments read` per reel; web-verified references):
    - `claude-now-has-its-own-browser` (Aftab Ahmad Khan, published Nov 27, 2026, ~85s, Hinglish narration + burned-in captions): Obscura, identified as h4ckf0r0day/obscura (Rust headless browser, Apache-2.0, ~38,929 stars). The video is a narrated explainer with screen captures, NOT a live demo: Chrome is the bottleneck (built for one human, one page at a time); Obscura is not a Chrome wrapper; shows the Claude interface, an Obscura grid ('Obscura 18 Pages'), a Claude research task, and a reCAPTCHA on chiangraitimes.com. Link DM-only (comment BROWSER). Caveats recorded: headless engine, not a sit-in browser; ScrapeOps flags detectable CDP automation flags; audio could not be transcribed, so narration is reported from captions/frames and the Facebook transcript. Audit note replaced with the verified facts.
    - `elite-futures-scalper-the-best-position` (Titans Of Tomorrow, Nov 24, ~40s): Pulcini's failed balance breakout — 'the best position trade in trading.' Animated chart only (no numbers, no instrument). Mechanics from the Chart Fanatics strategy page: buy iceberg appears but fails to hold (Broken Ice event), confirmed one ATR below the event zone (5-min Wilder's ATR), CME MBO via Bookmap. One commenter asks how to apply it — unanswered in comments; the reference answers the mechanics.
    - `telegram-is-playing-a-different-game` (Vaibhav Sisinty, Dec 3, ~105s): Durov's seven AI features (Blockchain Life 2026, Dubai, Dec 2). All seven are described in the video's narration (Facebook's `video_transcript`); five were also seen in frames (voice agent, tone fix, speech-to-text, free servers, smart contracts), while auto-translation and the smart news feed had no clear frame caught — narration-only, not caption-only (the first draft wrongly labelled them caption-only and put Premium-first on the translation feature; it belongs to the news feed). Status recorded: several features are beta, Premium-first or upcoming. Comments are mixed (WeChat did it years ago; bloatware; Premium paywall complaint). PROCESS FIX (from verifier round 1): `post read` sometimes returns a `video_transcript` — every future batch must cross-check records against it when present; the transcripts were sitting in the post JSONs and would have caught this. The same check was run over the batch 1–2 reels (8 of 10 have transcripts; the other two have none) and found one more correction — the Vela record's stop is 1.5x ATR, not 1.5R (transcript: '1.5 X ATR stop 3 R target'), fixed in this same version.
    - `the-market-data-most-retail-traders` (Titans Of Tomorrow, Nov 6, ~85s): CME MBO data — the order-by-order feed vs aggregated retail data; 'with 100% certainty' (his claim) whether a move is a stop run or people puking out of positions; stop runs usually more likely to reverse. Talking head only, no chart or data screen shown; narration reported from subtitle fragments, corroborated verbatim by Facebook's `video_transcript`.
    - `search-feels-effortless-five-decisions-make` (Design Motion, Oct 25, ~30s, motion-design demo with a voiceover — the transcript matches the on-screen text word for word): the five search decisions — full-screen sheet (one task), one step at a time (done steps fold to one line), count on the button ('Show 312 places' → 'Show 9 places'), map pill in the thumb zone (from the transcript and the closing checklist — the segment was too short to catch in isolation), recent searches in the empty state. Demo is an Airbnb-style travel search ('Port Alder', '12-15 Nov', '2 guests'). UX Engine is the creator's Claude Code plugin (9 skills, 4 commands, $79 one-time); link in bio, no URL on screen.
  - Durations are estimates — the signed-out Reels player shows no duration; recorded as such in each record's `video.method`. This watch could not transcribe audio (device browser), so narration is reported from burned-in subtitles/captions and sampled frames — and, where Facebook's `video_transcript` was available, from the transcript — never reconstructed into full sentences.
  - Real publish dates recorded on all 5 records (`published_known: true` — Nov 27, Nov 24, Dec 3, Nov 6, Oct 25, 2026) from `post read`.
  - Totals unchanged: 170 reels / 152 concepts; video-level 11→16; tabs All 149, AI 68, Finance 39, What's New 68, Consolidated 8, Potential fake 5.
- **Verification status:** builder's checks — embedded JSON == reels.json, `node --check` on page JS, seen.json bijection (170 permalinks exactly once each), boot-check ALL PASS at 1280/768/500 (172 cards, 16 video sections, tabs re-derived, no overflow, gate tag present). Independent verifier round 1: DO NOT PUSH on three defects — (1) Telegram features 2 and 7 wrongly labelled caption-only (the `video_transcript` describes all seven in the narration; Premium-first belongs to the news feed, not translation), (2) Telegram 'staking ~6.8%' unverified in any cited source, (3) Obscura 'startup <80ms' mislabels a page-load benchmark (51–84 ms; ScrapeOps measured startup 0.21 s). All three fixed (plus the UX voiceover correction and the Vela 1.5x ATR correction found by the transcript recheck of batches 1–2), rebuilt, and sent for narrow re-verification. Push only on PASS.
- **Still open:** backfill continues (136 caption-level concepts left) in batches of 5, newest first, stopping at 80% weekly usage; usage after batch 3 to be checked before batch 4. The pilot's `published_date` still shows the saved date (Dec 5) though `post read` gives Dec 4 — one-field correction for a future pass. Phone check by Ankit is the final gate — layout at 390px still not verified on a real device.

## 2026-12-05 — v1.2.3 — Backfill batch 2: 5 more concepts analyzed from the video

- **User request:** backfill, newest first in small batches, stop at 80% of the weekly Muse plan limit (Dec 5, 2026, 17:37 ET). Batch 2 = the next 5 newest caption-level concepts (all Dec 3 saves). Usage at batch start: 70%.
- **What changed:**
  - 5 concepts upgraded from caption-level to video-level (one browser watch of all 5 reels, Dec 5, 17:55–18:04 ET; `post read` + `post comments read` per reel; web-verified references):
    - `the-4-things-that-really-move` (Chart Fanatics, published Nov 9, 2026, ~42s, narration + auto-captions): Pulcini names all four drivers on screen and in narration — iceberg orders/stops, options flow (gamma levels), algos, program buying/selling — with his estimates (algos 70–80% of all trade; algos + options flow ~90–95%; program ~5%). Same four drivers confirmed on the Chart Fanatics strategy page.
    - `i-gave-claude-a-chart-screenshot` (Sanskar Prajapati, Nov 14, ~53s): Claude Trading Skills, identified as tradermonty/claude-trading-skills (MIT, ~9,000 stars, 62 production + 12 beta). The video shows NO live Claude session — a still chart, the presenter, and repo/position-sizer cards (example: $10,000 account, 1% risk, entry 162.85, stop 148.80). The on-screen repo card's "Star 0 / Fork 893" is a stale screenshot, recorded as such. Honesty flag, corrected after verifier round 1 (the first draft overstated it): the repo's own index marks no skill as having passed empirical validation (0 passed, 55 not verified, 9 N/A); financial logic review 1 passed, security review 23 passed, unit tests 13 passed, end-to-end replay 4 passed — most skills are not verified on most fields. Audit note replaced with the verified facts.
    - `free-open-source-bridge-between-claude` (Bhupesh Thukral, Nov 24, ~50s): a real screen-recorded demo — Claude Code drives the TradingView chart (symbol/timeframe switch, indicators, levels) and writes/compiles/debugs Pine Script until it runs; alerts set (narration). Repo verified live on GitHub (7,373 stars, 2,940 forks, 78 MCP tools, license NOASSERTION) with the README's Terms-of-Use and undocumented-API cautions. Audit note replaced.
    - `turn-a-simple-idea-into-a` (LuxAlgo, Nov 14, ~170s): Quant builds a 3-minute EMA-9 vs VWAP crossover in Vela from screenshots (rules: EMA9 below VWAP → puts, above → calls, exit on a candle breaching EMA9). On-screen October P&L +$255,183.81. Backtest figures are narration only (the sign-in dialog covered the picture): 40% win rate / $2,800 drawdown first run, 46% / 62 trades / 1.5R stop / 3R target after optimisation, 35 trades since July. Caveat recorded: LuxAlgo's own YouTube demo of the same strategy says the optimised version was NOT profitable over a longer stretch — the October P&L is not the out-of-sample result; two commenters make the same overfitting point.
    - `you-can-now-run-a-180b` (Sanskar Prajapati, Nov 29, ~53s): Magnitude, identified as magnitudedev/magnitude (Apache 2.0). The video is a presenter explainer with stock images — NO app, terminal or token counter is shown, and no model is named; the models come from search (Qwen 3.8 Flash Next 180B at 56 tok/s, DeepSeek V4.1 Flash 552B at 14 tok/s, Mac mini M5 Pro 48 GB — the makers' own benchmarks, decode speed at 2-bit quant, no independent confirmation). Audit note replaced.
  - Durations are estimates — the signed-out Reels player shows no duration; recorded as such in each record's `video.method`.
  - Real publish dates recorded on all 5 records (`published_known: true` — Nov 9, Nov 14, Nov 24, Nov 14, Nov 29, 2026) from `post read`.
  - Totals unchanged: 170 reels / 152 concepts; video-level 6→11; tabs All 149, AI 68, Finance 39, What's New 68, Consolidated 8, Potential fake 5.
  - `boot-check.js` fixed to derive the expected video-level count and version from the data/page instead of hardcoding 6 / v1.2.2 (it failed 4 checks on the first v1.2.3 run for that reason — test expectation, not a page defect).
- **Verification status:** builder's checks — embedded JSON == reels.json, `node --check` on page JS, seen.json bijection (170 permalinks exactly once each), boot-check ALL PASS at 1280/768/500 (172 cards, 11 video sections, tabs re-derived, no overflow, gate tag present), search-haystack spot checks ('tradermonty', 'tradingview-mcp', 'magnitude', 'qwen', '88.1%' each hit exactly 1 concept; 'iceberg' and 'vela' each hit 2, both legitimate — Pulcini's scalper concept and the Fable concept mention them too). Independent verifier: pending — push only on PASS.
- **Still open:** backfill continues (141 caption-level concepts left) in batches of 5, newest first, stopping at 80% weekly usage; usage after batch 2 to be checked before batch 3. The pilot's `published_date` still shows the saved date (Dec 5) though `post read` gives Dec 4 — one-field correction for a future pass. Phone check by Ankit is the final gate — layout at 390px still not verified on a real device.

## 2026-12-05 — v1.2.2 — Backfill batch 1: 5 newest concepts analyzed from the video

- **User request:** "Let's do backfill newest first in small batches. When we are at 80% of the weekly limit. Stop and we will then wait until it resets" (Dec 5, 2026, 17:37 ET). Batch size 5; unit = the concept's newest reel; hard stop at 80% of the weekly Muse plan limit (usage was 68% at batch start, reset Dec 8, 4:05 PM EST).
- **What changed:**
  - 5 concepts upgraded from caption-level to video-level (one browser watch of all 5 reels, Dec 5, 17:38–17:46 ET; `post read` + `post comments read` per reel; web-verified references):
    - `i-keep-getting-asked-so-i` (Ultimuttologist, published Sep 15, 2026, ~60s, narration + burned-in captions): Q&A launch; first answer is her 5-in-1 Bravura clippers — blade stays on, lengths change with a lever (#9–#40), for faces/paw pads/small dogs; not the workhorse; for non-professionals she recommends A5 blades instead. Simba note in the record: a professional detail trimmer (~$211), not Ankit's LM6. Commenter vs groomer disagreement recorded: one commenter says the blade "falls off easily if in tangles" — a Chewy reviewer reports the same hinge issue.
    - `stop-paying-for-basic-online-tools` (100xEngineers, Dec 4, ~48s, voiceover): JellyKit, 540+ free browser tools — narrated explainer over screenshots, NOT a live demo, no URL on screen. Both domains verified live Dec 5: jellykit.org (pinned comment) and jellykit.site (546 tools, "3,000,000+ users"). One commenter's "A hoax" is recorded as unattributed, not a verdict.
    - `a-stunning-and-modern-dashboard-animation` (Code XR, Dec 4, ~35s, music only): React Listings dashboard (448 homes, cards $350–$350,000), framer-motion + lucide-react in the code shown. Correction recorded: the on-screen "Check Caption for source code" points at nothing — the caption holds no link and the 20 comments read are all requests with no link given; source is gated.
    - `daily-planner-and-habit-tracker` (Code & Chill, Nov 28, ~28s, music only): Crestly template screen recording — Today board, 24:59 focus timer, settings; caption link verified live ($91 one-time, React + TypeScript + GSAP, v1.0.0 Nov 26, 2026, "the reel recorded from the real page"). The "user" shown (Elif Demir) is sample data.
    - `comment-trade-to-get-the-link` (Taher Shabaan, Oct 29, ~45s, narration): an 11-skill Claude pack for stock-market research (chart scanner, news tracker, entry levels, backtesting); animated graphics + a paper TSLA trade (BUY 10 shares $364.18, paper only) — no live Claude execution, no real money. Pack unnamed, link DM-only, so it cannot be identified or verified; the "Claude killed day traders" framing is recorded as the creator's pitch. Reference: how Claude skills actually install (`/plugin marketplace add` + `/plugin install`, or `npx skills add`) — the video's "paste this link and say install skill" is not the standard flow.
  - Durations are estimates — the signed-out Reels player shows no duration; recorded as such in each record's `video.method`.
  - Real publish dates now recorded on all 5 records (`published_known: true` — Sep 15, Dec 4, Dec 4, Nov 28, Oct 29, 2026) from `post read`, replacing the saved-date convention.
  - Totals unchanged: 170 reels / 152 concepts; video-level 1→6; tabs All 149, AI 68, Finance 39, What's New 68, Consolidated 8, Potential fake 5.
  - New local tooling (not in the repo): `boot-check.js` — serves the page from 127.0.0.1 and checks it in headless Chromium (card/tab counts, VIDEO sections, no overflow, search). `batch1-convert.py` — the batch-1 record writer.
- **Verification status:** builder's checks — embedded JSON == reels.json, `node --check` on page JS, seen.json bijection (170 permalinks exactly once each), boot-check ALL PASS at 1280/768/500 (172 cards, 6 video sections, tabs re-derived, no overflow, search 'Bravura' narrows to 1 card). First boot-check run had 5 apparent failures that were test artifacts, not page defects: `innerText` misses collapsed `<details>` bodies (fixed by using `textContent`) and the search count included the 19 static strategy + 4 verdict cards outside `#list` (fixed by scoping to `#list`) — both fixed in boot-check.js and re-run green. Independent verifier round 1 (Dec 5, 17:52 ET) re-derived everything clean EXCEPT two defects and returned DO NOT PUSH: (1) BLOCKING — the PIN gate tag was missing from v1.2.2 (root cause: the e5e98672 restore went to GitHub main only and never reached local staging, so the v1.2.1 rebuild shipped ungated; the live page has been ungated since v1.2.1 ~17:06 ET); (2) the dashboard-animation summary invented a "$350" low price — the watch lists only $1,400, $2,950, $350,000, $8,400. Both fixed the same day: gate tag restored as line 4, rebuild.py gained a gate guard (re-inserts + asserts, tested in /tmp/gate-test), boot-check.js gained a gate assertion, $350 replaced with the four verified prices in reels.json and batch1-convert.py. Independent verifier round 2 (Dec 5, 17:54 ET) re-checked only the two fixes + regression and returned PASS — pushable as v1.2.2.
- **Still open:** backfill continues (146 caption-level concepts left) in batches of 5, newest first, stopping at 80% weekly usage; usage after batch 1 to be checked before batch 2. The pilot's `published_date` still shows the saved date (Dec 5) though `post read` gives Dec 4 — one-field correction for a future pass. Phone check by Ankit is the final gate — layout at 390px still not verified on a real device.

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
