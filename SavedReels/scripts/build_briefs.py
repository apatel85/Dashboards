#!/usr/bin/env python3
"""Build the AI agent briefs (schema reel-brief/3) for SavedReels.

Usage (stdlib only, run from anywhere):
  python3 SavedReels/scripts/build_briefs.py          # write data/agent-briefs.jsonl
  python3 SavedReels/scripts/build_briefs.py --check  # verify only; exit 1 on any problem
  python3 SavedReels/scripts/build_briefs.py --queue  # list concepts whose header is missing or stale
  python3 SavedReels/scripts/build_briefs.py --stamp KEY [KEY ...]
        # after re-checking a header: set its fingerprint to the current record and updated to today

Two sources, one output:
  data/reels.json          owned by the reels analyzer (refresh/backfill). Read only here.
  data/brief-headers.json  owned by people and the weekly review. Hand-written header fields
                           (verdict, applies_to, open_video, ...) keyed by concept_key.
  data/agent-briefs.jsonl  generated: one line per concept = header + the analyzer's step fields.
                           This is what agents read.

The analyzer can rewrite reels.json and index.html freely; the headers survive because they
live in their own file. A header is "stale" when the record it was written against has
changed since (fingerprint differs): agents still get it, flagged, and the weekly review
re-checks it. Spec: SavedReels/AGENT_BRIEF_SPEC.md.
"""
import hashlib, json, os, re, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
REELS = os.path.join(ROOT, "data", "reels.json")
HEADERS = os.path.join(ROOT, "data", "brief-headers.json")
JSONL = os.path.join(ROOT, "data", "agent-briefs.jsonl")
SCHEMA = "reel-brief/3"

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


TAGS = {name for name, _, _ in PROJECTS}
HEADER_KEYS = ["what_it_is", "format", "purpose", "sponsored", "verdict", "applies_to",
               "open_video", "confidence", "watched_on", "updated", "fingerprint"]
STEP_KEYS = ["task", "inputs", "steps", "key_values", "claims", "entities", "caveats"]
DATE = re.compile(r"^\d{4}-\d{2}-\d{2}$")


def fingerprint(r):
    """Short hash of what a header is written against: the analyzer's content for the concept."""
    basis = {"level": r.get("analysis_level", "caption"), "summary": r.get("summary", ""),
             "bullets": r.get("bullets") or [],
             "reels": sorted(x.get("permalink", "") for x in r.get("reels") or []),
             "refs": sorted(x.get("url", "") for x in r.get("references") or [])}
    return hashlib.sha1(json.dumps(basis, sort_keys=True, ensure_ascii=False).encode()).hexdigest()[:12]


def evidence_of(r, h):
    if r.get("analysis_level") == "video":
        return "video"
    w = (h or {}).get("watched_on")
    return "video" if isinstance(w, str) and DATE.match(w) else "caption"


def urls(r):
    return [x["permalink"] for x in r.get("reels") or [] if x.get("permalink")]


def guessed_header(r):
    ev = evidence_of(r, None)
    return {
        "what_it_is": first_sentence(r.get("summary")),
        "format": guess_format(r), "purpose": guess_purpose(r), "sponsored": guess_sponsored(r),
        "verdict": guess_verdict(r), "applies_to": guess_applies(r),
        "open_video": {"need": "optional" if ev == "video" else "recommended",
                       "why": ("The analyzer watched the video; open it only for exact on-screen detail."
                               if ev == "video" else "Built from the caption only; nobody has watched the video yet."),
                       "look_for": []},
        "confidence": "low",
    }


def build(r, headers):
    key = r["concept_key"]
    h = headers.get(key)
    auto = h is None
    hdr = guessed_header(r) if auto else h
    ev = evidence_of(r, None if auto else h)
    ov = dict(hdr.get("open_video") or {})
    u = urls(r)
    ov["url"] = u[0] if u else ""
    if len(u) > 1:
        ov["other_urls"] = u[1:]
    if ev == "caption" and ov.get("need") in ("not-needed", "optional"):
        ov["need"] = "recommended"
    rating = (hdr.get("verdict") or {}).get("rating")
    verdict = hdr.get("verdict")
    if r.get("audit") == "potential-fake" and rating != "potential-fake":
        verdict = guess_verdict(r)
    line = {"concept_key": key, "title": r.get("title", ""), "category": r.get("category", ""),
            "schema": SCHEMA, "evidence": ev,
            "what_it_is": hdr.get("what_it_is"), "format": hdr.get("format"), "purpose": hdr.get("purpose"),
            "sponsored": hdr.get("sponsored"), "gated_link": guess_gated(r), "verdict": verdict,
            "applies_to": hdr.get("applies_to") or [], "open_video": ov, "confidence": hdr.get("confidence")}
    if not auto and h.get("watched_on"):
        line["watched_on"] = h["watched_on"]
    if not auto and h.get("corrections"):
        line["corrections"] = h["corrections"]
    ab = r.get("ai_brief") or {}
    for k in STEP_KEYS:
        if ab.get(k):
            line[k] = ab[k]
    line["header"] = {"source": "guessed" if auto else "hand",
                      "updated": None if auto else h.get("updated"),
                      "stale": False if auto else h.get("fingerprint") != fingerprint(r)}
    return line


def header_problems(key, h, known):
    out = []
    if key not in known:
        out.append(f"{key}: header has no matching concept in reels.json (renamed or merged?)")
    for k in HEADER_KEYS:
        if k != "watched_on" and k not in h:
            out.append(f"{key}: header.{k} missing")
    if h.get("format") not in FORMATS:
        out.append(f"{key}: bad format {h.get('format')}")
    if h.get("purpose") not in PURPOSES:
        out.append(f"{key}: bad purpose {h.get('purpose')}")
    if h.get("sponsored") not in (True, False, "unknown"):
        out.append(f"{key}: bad sponsored")
    v = h.get("verdict") or {}
    if v.get("rating") not in RATINGS - {"unrated"} or not v.get("reason"):
        out.append(f"{key}: verdict needs a rating other than unrated and a reason")
    if set(h.get("applies_to") or []) - TAGS or len(h.get("applies_to") or []) > 3:
        out.append(f"{key}: applies_to must be up to 3 of {sorted(TAGS)}")
    ov = h.get("open_video") or {}
    if ov.get("need") not in NEEDS or not ov.get("why"):
        out.append(f"{key}: bad open_video")
    if h.get("confidence") not in CONF:
        out.append(f"{key}: bad confidence")
    if "corrections" in h and not (isinstance(h["corrections"], list) and all(isinstance(x, str) for x in h["corrections"])):
        out.append(f"{key}: corrections must be a list of sentences")
    for k in ("watched_on", "updated"):
        if k in h and not (isinstance(h[k], str) and DATE.match(h[k])):
            out.append(f"{key}: {k} must be YYYY-MM-DD")
    return out


def main():
    check, queue = "--check" in sys.argv, "--queue" in sys.argv
    data = json.load(open(REELS, encoding="utf-8"))
    headers = json.load(open(HEADERS, encoding="utf-8")) if os.path.exists(HEADERS) else {}
    known = {r["concept_key"] for r in data}
    errs = [p for k, h in sorted(headers.items()) for p in header_problems(k, h, known)]
    for r in data:
        h = headers.get(r["concept_key"])
        if h and evidence_of(r, h) == "caption" and h.get("confidence") == "high":
            errs.append(f"{r['concept_key']}: caption-only brief cannot be high confidence")
    lines = [build(r, headers) for r in data]
    text = "".join(json.dumps(l, ensure_ascii=False, separators=(",", ":")) + "\n" for l in lines)
    missing = [l["concept_key"] for l in lines if l["header"]["source"] == "guessed"]
    stale = [l["concept_key"] for l in lines if l["header"]["stale"]]
    fp = {r["concept_key"]: fingerprint(r) for r in data}
    if queue:
        for k in missing:
            print("missing", k, fp[k])
        for k in stale:
            print("stale", k, fp[k])
        return
    if "--stamp" in sys.argv:
        today = os.environ.get("BRIEF_DATE") or __import__("datetime").date.today().isoformat()
        keys = sys.argv[sys.argv.index("--stamp") + 1:]
        for k in keys:
            if k not in headers or k not in fp:
                sys.exit(f"--stamp: no header or no concept for {k}")
            headers[k]["fingerprint"], headers[k]["updated"] = fp[k], today
        open(HEADERS, "w", encoding="utf-8").write(json.dumps(dict(sorted(headers.items())), indent=1, ensure_ascii=False) + "\n")
        print(f"stamped {len(keys)}; run again without --stamp to rebuild the JSONL")
        return
    if check:
        if not os.path.exists(JSONL) or open(JSONL, encoding="utf-8").read() != text:
            errs.append("data/agent-briefs.jsonl is out of date; run without --check")
    else:
        open(JSONL, "w", encoding="utf-8").write(text)
    print(f"{len(data)} concepts: {len(data) - len(missing)} with a hand header "
          f"({len(stale)} stale), {len(missing)} guessed")
    if errs:
        print("\n".join(errs))
        sys.exit(1)
    print("check passed" if check else "written")


if __name__ == "__main__":
    main()
