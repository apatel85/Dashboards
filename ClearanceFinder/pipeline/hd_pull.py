#!/usr/bin/env python3
"""ClearanceFinder HD pull — runs in GitHub Actions (see
.github/workflows/clearancefinder-hd.yml) or locally. Same GraphQL
searchModel call homedepot.com makes; clearance signal pricing.clearance,
stock = pickup/bopis qty at anchor store. Polite sequential pace, honest UA,
back off on 403/206. Writes hd-rows.json + hd-summary.json next to itself.
Usage: hd_pull.py [--stores 982,4617] [--cap 30]
"""
import argparse, json, os, subprocess, sys, time

HERE = os.path.dirname(os.path.abspath(__file__))
QUERY = open(os.path.join(HERE, "searchModel.graphql")).read()
NAV = "N-5yc1vZbwo6vZ1z175a5"
# storeId, display name, dist mi, zip, home-store (keep all vs steep tiers)
STORES = [
    ("982", "East Windsor #0982", 0, "08520", True),
    ("927", "Hamilton #0927", 7.75, "08520", False),
    ("921", "West Windsor #0921", 8.24, "08520", False),
    ("6917", "South Brunswick #6917", 9.55, "08520", False),
    ("976", "Ewing #0976", 12.31, "08520", False),
    ("961", "Freehold #0961", 12.45, "08520", False),
    ("6911", "Marlboro #6911", 13.02, "08520", False),
    ("918", "Milltown #0918", 14.10, "08520", False),
    ("957", "Old Bridge II #0957", 17.64, "08520", False),
    ("4617", "Springfield VA #4617", 0.82, "22150", False),
    ("4640", "Annandale VA #4640", 3.52, "22150", False),
    ("4603", "Alexandria VA #4603", 3.98, "22150", False),
    ("4638", "Hybla Valley VA #4638", 5.58, "22150", False),
    ("4608", "Falls Church VA #4608", 6.86, "22150", False),
    ("4605", "Merrifield VA #4605", 7.42, "22150", False),
    ("4639", "Fairfax Circle VA #4639", 7.79, "22150", False),
]
HEADERS = ["-H", "Content-Type: application/json",
           "-H", "x-experience-name: general-merchandise",
           "-H", "x-hd-dc: origin", "-H", "x-debug: false",
           "-H", "Referer: https://www.homedepot.com/b/In-Store-Clearance/Pick-Up-Today/" + NAV,
           "-H", "User-Agent: ClearanceFinder personal dashboard refresh (contact: apatel85@gmail.com)"]
URL = "https://apionline.homedepot.com/federation-gateway/graphql?opname=searchModel"

def fetch(sid, start):
    body = {"operationName": "searchModel",
            "variables": {"storeId": sid, "startIndex": start, "pageSize": 24,
                          "navParam": NAV, "storefilter": "IN_STORE",
                          "channel": "DESKTOP", "isBrandPricingPolicyCompliant": True},
            "query": QUERY}
    for attempt in range(3):
        time.sleep(2.5)
        p = subprocess.run(["curl", "-s", "-w", "\n%{http_code}", "-X", "POST", URL]
                           + HEADERS + ["--data", json.dumps(body)],
                           capture_output=True, text=True, timeout=60)
        out, _, code = p.stdout.rpartition("\n")
        if code == "200":
            return json.loads(out)
        print(f"  {sid}@{start} HTTP {code} try{attempt+1}", flush=True)
        time.sleep(45 * (attempt + 1))
    raise RuntimeError(f"store {sid} blocked (last HTTP {code})")

def stock_at(p, sid):
    for o in (p.get("fulfillment") or {}).get("fulfillmentOptions") or []:
        if o.get("type") != "pickup":
            continue
        for s in o.get("services") or []:
            for l in s.get("locations") or []:
                if str(l.get("locationId")) == sid:
                    return (l.get("inventory") or {}).get("quantity") or 0
    return 0

def sweep(sid, name, dist, zipc, home, cap, today):
    got, start, total = {}, 0, None
    while total is None or start < total:
        sm = fetch(sid, start)["data"]["searchModel"]
        total = sm["searchReport"]["totalProducts"]
        for p in sm["products"]:
            got[p["itemId"]] = p
        start += 24
        if start > 720:
            break
    rows = []
    for p in got.values():
        pr = p.get("pricing") or {}
        cl = pr.get("clearance")
        if not cl or not cl.get("value"):
            continue
        qty = stock_at(p, sid)
        if qty <= 0:
            continue
        reg = pr.get("original") or pr.get("value")
        clr = cl["value"]
        if not reg or clr >= reg:
            continue
        save = round(reg - clr, 2)
        pct = round(save / reg * 100, 1)
        if not home and not (pct >= 50 or (pct >= 40 and save >= 50) or (pct >= 30 and save >= 100)):
            continue
        ident = p.get("identifiers") or {}
        brand, label = ident.get("brandName") or "", ident.get("productLabel") or ""
        pname = label if label.lower().startswith(brand.lower()) else (brand + " " + label).strip()
        imgs = (p.get("media") or {}).get("images") or []
        rows.append({"name": pname, "store": name, "dist": dist, "cat": "Other",
                     "sku": ident.get("storeSkuNumber") or "Not shown on listing",
                     "internet": str(p["itemId"]), "model": ident.get("modelNumber") or "",
                     "clearance": clr, "regular": reg, "save": save, "pct": pct,
                     "stock": qty, "loc": "Not shown on listing", "rating": "",
                     "img": imgs[0]["url"].replace("<SIZE>", "600") if imgs else "",
                     "url": "https://www.homedepot.com" + (ident.get("canonicalUrl") or f"/p/{p['itemId']}"),
                     "note": "", "retailer": "Home Depot", "first_seen": today, "zip": zipc})
    rows.sort(key=lambda r: (-r["pct"], -r["save"]))
    kept_all = len(rows)
    if not home and cap:
        rows = rows[:cap]
    return rows, {"listed": total, "kept_steep": kept_all, "kept": len(rows)}

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--stores", default="", help="comma storeIds; default all")
    ap.add_argument("--cap", type=int, default=30)
    a = ap.parse_args()
    today = time.strftime("%Y-%m-%d")
    want = [s.strip() for s in a.stores.split(",") if s.strip()]
    stores = [s for s in STORES if not want or s[0] in want]
    rows, summary = [], {}
    for sid, name, dist, zipc, home in stores:
        try:
            r, s = sweep(sid, name, dist, zipc, home, a.cap, today)
            rows += r
            summary[name] = s
            print(f"{name}: listed {s['listed']} steep {s['kept_steep']} kept {s['kept']}", flush=True)
        except Exception as e:
            summary[name] = {"error": str(e)}
            print(f"{name}: FAILED {e}", flush=True)
    rows.sort(key=lambda r: (-r["pct"], -r["save"]))
    json.dump(rows, open(os.path.join(HERE, "hd-rows.json"), "w"), indent=1)
    json.dump({"date": today, "stores": summary, "rows": len(rows)},
              open(os.path.join(HERE, "hd-summary.json"), "w"), indent=1)
    ok = sum(1 for v in summary.values() if "error" not in v)
    print(f"TOTAL rows {len(rows)} stores ok {ok}/{len(stores)}")
    if ok == 0:
        sys.exit("All stores blocked — not publishing empty pull")

if __name__ == "__main__":
    main()
