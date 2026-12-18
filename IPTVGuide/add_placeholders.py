#!/usr/bin/env python3
"""Add honest placeholder programmes for loop channels with no real EPG.

Show loops (name is the show): title = show name.
Movie loops (CINEMANIA/HOLLYWOOD/BOLLYWOOD numbered etc.): title says the
movie title is unavailable - never invent one.
Reads dist/guide.xml + channels.csv, writes dist/guide-full.xml(.gz).
"""
import csv, gzip, re, sys
import xml.etree.ElementTree as ET
from datetime import datetime, timedelta, timezone
from pathlib import Path

MOVIE_LOOP = re.compile(
    r"(CINEMANIA|HOLLYWOOD MOVIES|BOLLYWOOD MOVIES|ENGLISH MOVIES|HINDI MOVIES|"
    r"MOVIES \d+|PREMIUM MOVIES)", re.I)

def title_for(name, category):
    clean = re.sub(r"^[^|:]{1,12}[|:]\s*", "", name).strip()
    clean = re.sub(r"\s+(FHD|HD|UHD|4K|SD)$", "", clean, flags=re.I)
    if MOVIE_LOOP.search(clean) or "CINEMANIA" in category.upper():
        if re.search(r"\d+\s*$", clean) or MOVIE_LOOP.search(clean):
            return f"{clean.title()} - movie loop (title unavailable)"
    return clean.title()

def main(days=3, block_hours=4):
    base = Path(__file__).parent
    tree = ET.parse(base / "dist/guide.xml"); root = tree.getroot()
    have = {p.get("channel") for p in root.findall("programme")}
    rows = {r["tvg_id"]: r for r in csv.DictReader(
        open(base / "channels.csv", encoding="utf-8-sig"))}
    now = datetime.now(timezone.utc).replace(minute=0, second=0, microsecond=0)
    start = now - timedelta(hours=block_hours)
    fmt = lambda d: d.strftime("%Y%m%d%H%M%S +0000")
    added = 0
    for ch in root.findall("channel"):
        cid = ch.get("id")
        if cid in have:
            continue
        r = rows.get(cid, {})
        name = r.get("name") or (ch.findtext("display-name") or cid)
        title = title_for(name, r.get("category", ""))
        for i in range(days * 24 // block_hours):
            s = start + timedelta(hours=block_hours * i)
            p = ET.SubElement(root, "programme", {
                "start": fmt(s), "stop": fmt(s + timedelta(hours=block_hours)),
                "channel": cid})
            ET.SubElement(p, "title").text = title
            ET.SubElement(p, "desc").text = (
                "24/7 loop channel. No published schedule exists for this "
                "channel; programme title unavailable." if "unavailable" in title
                else "24/7 loop channel showing this programme continuously; "
                     "episode unavailable.")
            added += 1
    xml = ET.tostring(root, encoding="unicode", xml_declaration=True)
    (base / "dist/guide-full.xml").write_text(xml, encoding="utf-8")
    (base / "dist/guide-full.xml.gz").write_bytes(
        gzip.compress(xml.encode(), mtime=0))
    print(f"placeholder programmes added: {added} "
          f"for {sum(1 for c in root.findall('channel') if c.get('id') not in have)} channels")
    return 0

if __name__ == "__main__":
    sys.exit(main())
