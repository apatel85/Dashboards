#!/usr/bin/env python3
"""Fill and check the AI agent brief (schema reel-brief/2) on every SavedReels concept.

Usage (stdlib only, run from anywhere):
  python3 SavedReels/scripts/build_briefs.py          # fill missing fields, write files
  python3 SavedReels/scripts/build_briefs.py --check  # verify only; exit 1 on any problem

What it does:
  1. Every record in data/reels.json gets ai_brief with the v2 fields (see AGENT_BRIEF_SPEC.md).
     Hand-written fields are never overwritten. Fields it has to guess are recomputed only while
     ai_brief.auto is true; a person or the analyzer sets auto to false after writing them.
  2. Writes data/agent-briefs.jsonl: one compact line per concept for agents.
  3. Copies data/reels.json into the embedded <script id="data"> block of index.html.
"""
import json, os, re, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
REELS = os.path.join(ROOT, "data", "reels.json")
JSONL = os.path.join(ROOT, "data", "agent-briefs.jsonl")
HTML = os.path.join(ROOT, "index.html")
SCHEMA = "reel-brief/2"

FORMATS = {"talking-head", "interview-clip", "screen-recording", "presenter-with-graphics",
           "motion-graphic", "whiteboard", "demo", "b-roll-voiceover", "unknown"}
PURPOSES = {"tool-showcase", "how-to", "strategy-rule", "opinion-insight", "news",
            "list-roundup", "promo", "unknown"}
RATINGS = {"use", "try-with-care", "reference-only", "skip", "potential-fake", "unrated"}
NEEDS = {"not-needed", "optional", "recommended", "required"}
CONF = {"high", "medium", "low"}
V2_KEYS = ["schema", "evidence", "what_it_is", "format", "purpose", "sponsored", "gated_link",
           "verdict", "applies_to", "open_video", "confidence", "updated", "auto"]

# Words that point a reel at one of Ankit's projects. Guessed tags only; hand-written ones win.
# Each entry: (tag, categories it may come from (None = any), regex on the reel's text).
PROJECTS = [
    ("trading-bots", {"Finance"}, r"\b(backtest\w*|strateg\w+|stop[- ]loss\w*|stops|trader|trading|futures|scalp\w*|rsi|moving average|200-day|order flow|tape|options|risk|size|sizing)\b"),
    ("trading-bots", None, r"\b(tradingview|backtest\w*|trading (skills?|bot|strategy|strategies))\b"),
    ("market-strategist", {"Finance"}, r"\b(stocks?|earnings|valuation|fundamentals?|sector|etfs?|portfolio|investors?|s&p|nasdaq|shares)\b"),
    ("agent-setup", None, r"\b(agents?|claude code|codex|mcp|harness|prompts?|llms?|subagents?|cursor|automation|n8n)\b"),
    ("skills-library", None, r"\b(skills?|claude\.md|agents\.md|plugins?)\b"),
    ("ux-design", {"Design & Web", "AI"}, r"\b(ui|ux|design|figma|icons?|motion|typography|fonts?|layout|components?|design system|dashboard design)\b"),
    ("webapp", {"Design & Web", "AI"}, r"\b(web ?apps?|website|supabase|vercel|deploy\w*|frontend|backend|database|server|pwa)\b"),
    ("content-marketing", None, r"\b(marketing|seo|lead gen\w*|audience|followers|ad campaigns?|ugc|brand deals?)\b"),
    ("family-learning", {"Education & Math"}, r"."),
    ("pet-care", {"Pets & Simba"}, r"."),
]


def first_sentence(text, limit=220):
    text = (text or "").strip()
    m = re.match(r"(.+?[.!?])(\s|$)", text)
    s = m.group(1) if m else text
    return s if len(s) <= limit else s[: limit - 1].rstrip() + "…"


def hay(r):
    b = r.get("ai_brief") or {}
    parts = [r.get("title", ""), r.get("summary", ""), " ".join(r.get("bullets") or []),
             b.get("task", ""), " ".join(b.get("entities") or [])]
    return " ".join(parts).lower()


def guess_format(r):
    if r.get("analysis_level") != "video":
        return "unknown"
    b = " ".join(r.get("bullets") or []).lower()
    rules = [("whiteboard", "whiteboard"), ("interview", "interview-clip"),
             ("talking head", "talking-head"), ("talking-head", "talking-head"),
             ("screen recording", "screen-recording"), ("readme", "screen-recording"),
             ("scrolling", "screen-recording"), ("demo", "demo"), ("b-roll", "b-roll-voiceover"),
             ("animated", "motion-graphic"), ("presenter", "presenter-with-graphics"),
             ("close-up", "talking-head")]
    for word, fmt in rules:
        if word in b:
            return fmt
    return "unknown"


def guess_purpose(r):
    h = hay(r)
    if re.search(r"github|repo\b|open-source|open source|mcp server|\bapp\b|tool", h):
        return "tool-showcase"
    if r.get("category") == "Finance" and re.search(r"rule|never|always|stop|size|trend|strategy", h):
        return "strategy-rule"
    if re.search(r"\bstep\b|how to|steps|trick|recipe", h):
        return "how-to"
    if re.search(r"\b(best|top \d|ranked|\d+ (tools|apps|libraries|indicators))", h):
        return "list-roundup"
    return "unknown"


def guess_sponsored(r):
    h = hay(r)
    if re.search(r"paid partnership|#ad\b|sponsored|#\w*partner", h):
        return True
    return "unknown"


def guess_gated(r):
    if any(l.get("status") == "dm-only" for l in r.get("links") or []):
        return True
    return bool(re.search(r"\bcomment ['‘“\"]?[A-Z]{2,}", r.get("summary", "")))


def guess_verdict(r):
    if r.get("audit") == "potential-fake":
        return {"rating": "potential-fake", "reason": "Flagged by the repo audit as possibly fake or oversold; see the audit note."}
    return {"rating": "unrated", "reason": "Not rated yet; read the summary, claims and caveats before acting."}


def guess_applies(r):
    h = hay(r)
    tags = []
    for name, cats, pat in PROJECTS:
        if name in tags or (cats and r.get("category") not in cats):
            continue
        if re.search(pat, h):
            tags.append(name)
    return tags[:3]


def open_video(r, evidence):
    urls = [x["permalink"] for x in r.get("reels") or []]
    if evidence == "video":
        ov = {"need": "optional",
              "why": "This brief was written from the video; open it only for exact on-screen detail.",
              "look_for": []}
    else:
        ov = {"need": "recommended",
              "why": "This brief was built from the caption only; nobody has watched the video yet.",
              "look_for": ["what the video actually shows (format and on-screen text)",
                           "tool, repo, ticker or product names",
                           "numbers or steps the narration states"]}
    ov["url"] = urls[0] if urls else ""
    if len(urls) > 1:
        ov["other_urls"] = urls[1:]
    return ov


DATE = re.compile(r"^\d{4}-\d{2}-\d{2}$")


def evidence_of(r):
    """video if the record was analysed from the video, or a person watched it later (watched_on)."""
    if r.get("analysis_level") == "video":
        return "video"
    w = (r.get("ai_brief") or {}).get("watched_on")
    return "video" if isinstance(w, str) and DATE.match(w) else "caption"


def fill(r, today):
    b = r.setdefault("ai_brief", {})
    auto = b.get("schema") != SCHEMA or b.get("auto", False)
    evidence = evidence_of(r)
    guessed = {
        "evidence": evidence,
        "what_it_is": first_sentence(r.get("summary")),
        "format": guess_format(r),
        "purpose": guess_purpose(r),
        "sponsored": guess_sponsored(r),
        "gated_link": guess_gated(r),
        "verdict": guess_verdict(r),
        "applies_to": guess_applies(r),
        "open_video": open_video(r, evidence),
        "confidence": "medium" if evidence == "video" else "low",
    }
    for k, v in guessed.items():
        if k not in b or (auto and b.get("auto", True)):
            b[k] = v
    # Facts that must always track the record, whoever wrote the brief.
    b["evidence"] = evidence
    b["gated_link"] = guess_gated(r) or b.get("gated_link", False) is True
    ov = b.setdefault("open_video", open_video(r, evidence))
    urls = [x["permalink"] for x in r.get("reels") or []]
    ov["url"] = urls[0] if urls else ""
    if len(urls) > 1:
        ov["other_urls"] = urls[1:]
    else:
        ov.pop("other_urls", None)
    if evidence == "caption" and ov.get("need") in ("not-needed", "optional"):
        ov["need"] = "recommended"
    if r.get("audit") == "potential-fake":
        b["verdict"] = guessed["verdict"] if b.get("verdict", {}).get("rating") != "potential-fake" else b["verdict"]
    b["schema"] = SCHEMA
    b.setdefault("auto", auto)
    b.setdefault("updated", today)
    # Keep a stable key order: v2 header first, then the step-level fields.
    order = ["schema", "evidence", "what_it_is", "format", "purpose", "sponsored", "gated_link",
             "verdict", "applies_to", "open_video", "confidence", "task", "inputs", "steps",
             "key_values", "claims", "entities", "caveats", "watched_on", "updated", "auto"]
    r["ai_brief"] = {k: b[k] for k in order if k in b} | {k: v for k, v in b.items() if k not in order}


def problems(r):
    out = []
    b = r.get("ai_brief")
    key = r.get("concept_key")
    if not isinstance(b, dict):
        return [f"{key}: no ai_brief"]
    for k in V2_KEYS:
        if k not in b:
            out.append(f"{key}: ai_brief.{k} missing")
    if b.get("schema") != SCHEMA:
        out.append(f"{key}: schema is not {SCHEMA}")
    if b.get("format") not in FORMATS:
        out.append(f"{key}: bad format {b.get('format')}")
    if b.get("purpose") not in PURPOSES:
        out.append(f"{key}: bad purpose {b.get('purpose')}")
    if b.get("sponsored") not in (True, False, "unknown"):
        out.append(f"{key}: bad sponsored")
    v = b.get("verdict") or {}
    if v.get("rating") not in RATINGS or not v.get("reason"):
        out.append(f"{key}: bad verdict")
    ov = b.get("open_video") or {}
    if ov.get("need") not in NEEDS or not ov.get("why") or not ov.get("url", "").startswith("https://"):
        out.append(f"{key}: bad open_video")
    if b.get("confidence") not in CONF:
        out.append(f"{key}: bad confidence")
    ev = evidence_of(r)
    if "watched_on" in b and not (isinstance(b["watched_on"], str) and DATE.match(b["watched_on"])):
        out.append(f"{key}: watched_on must be YYYY-MM-DD")
    if b.get("evidence") != ev:
        out.append(f"{key}: evidence should be {ev}")
    if ev == "caption" and b.get("confidence") == "high":
        out.append(f"{key}: caption-only brief cannot be high confidence")
    if not b.get("auto") and b.get("verdict", {}).get("rating") == "unrated":
        out.append(f"{key}: hand-written brief still unrated")
    return out


def compact(r):
    b = r["ai_brief"]
    keep = ["what_it_is", "evidence", "format", "purpose", "sponsored", "gated_link", "verdict",
            "applies_to", "confidence", "task", "steps", "claims", "caveats", "open_video", "watched_on"]
    line = {"concept_key": r["concept_key"], "title": r["title"], "category": r["category"]}
    line.update({k: b[k] for k in keep if k in b})
    return line


def main():
    check = "--check" in sys.argv
    today = os.environ.get("BRIEF_DATE") or __import__("datetime").date.today().isoformat()
    raw = open(REELS, encoding="utf-8").read()
    data = json.loads(raw)
    if not check:
        for r in data:
            fill(r, today)
    errs = [p for r in data for p in problems(r)]
    reels_text = json.dumps(data, indent=1, ensure_ascii=False) + "\n"
    embedded = json.dumps(data, ensure_ascii=False, separators=(",", ":"))
    if "</" in embedded:
        errs.append("data contains '</', which would break the embedded script block")
    jsonl_text = "".join(json.dumps(compact(r), ensure_ascii=False, separators=(",", ":")) + "\n" for r in data)
    html = open(HTML, encoding="utf-8").read()
    m = re.search(r'(<script type="application/json" id="data">)(.*?)(</script>)', html, re.S)
    if not m:
        errs.append("index.html: embedded data block not found")
    if check:
        if raw != reels_text:
            errs.append("data/reels.json is not in canonical form; run without --check")
        if m and m.group(2) != embedded:
            errs.append("index.html embedded data differs from data/reels.json")
        if not os.path.exists(JSONL) or open(JSONL, encoding="utf-8").read() != jsonl_text:
            errs.append("data/agent-briefs.jsonl is out of date")
    else:
        open(REELS, "w", encoding="utf-8").write(reels_text)
        open(JSONL, "w", encoding="utf-8").write(jsonl_text)
        if m:
            html = html[: m.start(2)] + embedded + html[m.end(2):]
            open(HTML, "w", encoding="utf-8").write(html)
    auto = sum(1 for r in data if r["ai_brief"].get("auto"))
    print(f"{len(data)} concepts, {sum(r.get('reel_count', 1) for r in data)} reels, "
          f"{len(data) - auto} hand-written briefs, {auto} auto briefs")
    if errs:
        print("\n".join(errs))
        sys.exit(1)
    print("check passed" if check else "written")


if __name__ == "__main__":
    main()
