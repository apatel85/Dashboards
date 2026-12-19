#!/usr/bin/env python3
"""Build a merged XMLTV guide for a fixed channel list from public XMLTV sources.

Input mapping (channels.csv):
    name,tvg_id,match_id,match_name
    Zee Cinema,ZeeCinema.in,ZeeCinema.in,
    Example US,Example.us,,Example Channel

Matching rank per source channel: 0 exact match_id, 1 exact normalised
match_name/display-name, 2 same with quality tokens (HD/SD/4K...) dropped.
No fuzzy matching: a wrong movie is worse than a gap.

Exactly ONE source channel supplies each wanted channel: the best
(rank, source order) candidate that actually has programmes in the window.
Live check 2026-12-18 showed why: merging every match stacked Zee Cinema
SD + HD + a second provider's feed into one channel with overlapping,
conflicting movies. Programmes are rewritten to the playlist tvg_id so the
player can attach them. Sources may be https URLs or local .xml/.xml.gz
paths (the latter for tests).
"""
import argparse, csv, gzip, io, json, re, sys, urllib.request
import xml.etree.ElementTree as ET
from xml.sax.saxutils import escape, quoteattr
from datetime import datetime, timedelta, timezone
from pathlib import Path

QUALITY = {"hd", "fhd", "uhd", "4k", "sd"}

def norm_strict(s):
    # Preserve + and & as words: AMC+ must not collapse to AMC,
    # &XPLORE must not collapse to XPLORE.
    s = (s or "").lower().replace("+", "plus").replace("&", "and")
    return re.sub(r"[^a-z0-9]+", "", s)

def norm(s):
    # Drop quality only as whole tokens: stripping the substring "hd"
    # anywhere mangles real names and merges SD/HD feeds into one match.
    s = (s or "").lower().replace("+", " plus ").replace("&", " and ")
    return "".join(t for t in re.split(r"[^a-z0-9]+", s)
                   if t and t not in QUALITY)

def open_source(src):
    if re.match(r"https?://", src):
        req = urllib.request.Request(src, headers={"User-Agent": "iptv-epg-builder/0.1"})
        raw = urllib.request.urlopen(req, timeout=60).read()
    else:
        raw = Path(src).read_bytes()
    if src.endswith(".gz") or raw[:2] == b"\x1f\x8b":
        raw = gzip.decompress(raw)
    return io.BytesIO(raw)

def parse_time(s):
    # XMLTV: YYYYMMDDHHMMSS +0000 (offset optional)
    m = re.match(r"(\d{14})\s*([+-]\d{4})?", s or "")
    if not m:
        return None
    dt = datetime.strptime(m.group(1), "%Y%m%d%H%M%S")
    off = m.group(2) or "+0000"
    sign = 1 if off[0] == "+" else -1
    delta = sign * timedelta(hours=int(off[1:3]), minutes=int(off[3:5]))
    return (dt - delta).replace(tzinfo=timezone.utc)

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--config", default="sources.json")
    ap.add_argument("--channels", default="channels.csv")
    ap.add_argument("--out-dir", default="dist")
    ap.add_argument("--days", type=int, default=7)
    args = ap.parse_args()

    base = Path(args.config).resolve().parent
    sources = json.loads(Path(args.config).read_text())["sources"]
    with open(args.channels, newline="", encoding="utf-8-sig") as f:
        wanted = [r for r in csv.DictReader(f) if r.get("name") and r.get("tvg_id")]
    by_id = {}
    for r in wanted:
        if r.get("match_id"):
            by_id.setdefault(r["match_id"], []).append(r)
    by_strict, by_loose = {}, {}
    for r in wanted:
        for key in (r.get("match_name"), r["name"]):
            if key:
                for table, k in ((by_strict, norm_strict(key)), (by_loose, norm(key))):
                    if r not in table.setdefault(k, []):
                        table[k].append(r)

    now = datetime.now(timezone.utc)
    window_end = now + timedelta(days=args.days)
    # (tvg_id, source_idx, source_channel_id) -> candidate buffer
    candidates, source_report, order = {}, [], 0

    for sidx, source in enumerate(sources):
        label, loc = source["name"], source["url"]
        if not re.match(r"https?://", loc) and not Path(loc).is_absolute():
            loc = str(base / loc)
        try:
            stream = open_source(loc)
        except Exception as e:  # keep building from the remaining sources
            source_report.append({"source": label, "error": str(e)})
            continue
        id_map = {}  # source channel id -> (wanted row, rank)
        for event, elem in ET.iterparse(stream, events=("end",)):
            if elem.tag == "channel":
                names = [d.text or "" for d in elem.findall("display-name")]
                hits = [(r, 0) for r in by_id.get(elem.get("id"), [])]
                if not hits:
                    hits = [(r, 1) for n in names for r in by_strict.get(norm_strict(n), [])]
                if not hits:
                    hits = [(r, 2) for n in names for r in by_loose.get(norm(n), [])]
                # dedupe rows, keep best rank
                best = {}
                for r, rank in hits:
                    if r["tvg_id"] not in best or rank < best[r["tvg_id"]][1]:
                        best[r["tvg_id"]] = (r, rank)
                if best:
                    id_map[elem.get("id")] = list(best.values())
                elem.clear()
            elif elem.tag == "programme":
                hits = id_map.get(elem.get("channel")) or []
                start, stop = parse_time(elem.get("start")), parse_time(elem.get("stop"))
                title = (elem.findtext("title") or "").strip()
                for row, rank in hits:
                  if title and stop and start and stop > now - timedelta(hours=6) and start < window_end:
                      key = (row["tvg_id"], sidx, elem.get("channel"))
                      cand = candidates.setdefault(key, {
                          "row": row, "rank": rank, "source_idx": sidx,
                          "source": label, "source_channel_id": elem.get("channel"),
                          "order": order, "programmes": [], "seen": set()})
                      order += 1
                      dedup = (start, title.lower())
                      if dedup not in cand["seen"]:
                          cand["seen"].add(dedup)
                          elem.set("channel", row["tvg_id"])
                          cand["programmes"].append(
                              (start, ET.tostring(elem, encoding="unicode")))
                elem.clear()
        source_report.append({"source": label, "programmes_kept": 0,
                              "channels_matched": 0})

    def wanted_country(r):
        tid=(r.get("tvg_id") or "").lower(); cat=(r.get("category") or "").upper()
        if tid.endswith(".in") or "INDIA" in cat or r["name"].startswith("IN|"):
            return "IN"
        if tid.endswith(".us") or "USA" in cat or r["name"].startswith("US|"):
            return "US"
        return None
    # One winner per wanted channel: country match first (an India channel
    # must not take the US schedule of a same-named channel), then rank.
    programmes, matched, chosen = [], set(), {}
    for r in wanted:
        pool = [c for c in candidates.values()
                if c["row"]["tvg_id"] == r["tvg_id"] and c["programmes"]]
        if not pool:
            continue
        wc = wanted_country(r)
        best = min(pool, key=lambda c: (
            0 if wc and sources[c["source_idx"]].get("country") == wc else 1,
            c["rank"], c["source_idx"], c["order"]))
        programmes.extend(best["programmes"])
        matched.add(r["tvg_id"])
        chosen[r["name"]] = {"source": best["source"],
                             "source_channel_id": best["source_channel_id"],
                             "match_rank": best["rank"],
                             "programmes": len(best["programmes"]),
                             "candidates_skipped": len(pool) - 1}
        rep = source_report[best["source_idx"]]
        rep["programmes_kept"] += len(best["programmes"])
        rep["channels_matched"] += 1

    programmes.sort(key=lambda p: p[0])  # UTC start, offsets differ per source
    out = Path(args.out_dir); out.mkdir(parents=True, exist_ok=True)
    chans = "\n".join(
        f'  <channel id={quoteattr(r["tvg_id"])}><display-name>{escape(r["name"])}</display-name></channel>'
        for r in wanted)
    xml = ('<?xml version="1.0" encoding="UTF-8"?>\n<tv generator-info-name="iptv-epg-builder">\n'
           + chans + "\n" + "\n".join("  " + p[1].strip() for p in programmes) + "\n</tv>\n")
    (out / "guide.xml").write_text(xml, encoding="utf-8")
    (out / "guide.xml.gz").write_bytes(gzip.compress(xml.encode(), mtime=0))
    coverage = {
        "generated_utc": now.isoformat(), "days": args.days,
        "channels_wanted": len(wanted), "channels_with_programmes": len(matched),
        "programmes": len(programmes), "sources": source_report,
        "chosen": chosen,
        "unmatched": [r["name"] for r in wanted if r["tvg_id"] not in matched],
    }
    (out / "coverage.json").write_text(json.dumps(coverage, indent=2), encoding="utf-8")
    print(json.dumps(coverage, indent=2))
    return 0 if matched else 1

if __name__ == "__main__":
    sys.exit(main())
