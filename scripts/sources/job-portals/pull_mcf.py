"""Pull accounts-staff job ads from MyCareersFuture's public API into raw.json.

Usage: python -I pull_mcf.py <out_dir>
"""
import json, sys, time, urllib.parse, urllib.request
from pathlib import Path

OUT = Path(sys.argv[1])
TERMS = ["accounts executive", "accounts assistant", "accounts officer", "accounts clerk",
         "accounting executive", "accounting assistant", "bookkeeper", "accounts payable",
         "accounts receivable", "account assistant", "finance executive", "finance assistant"]
API = "https://api.mycareersfuture.gov.sg/v2/jobs"

def get(params):
    url = API + "?" + urllib.parse.urlencode(params)
    for attempt in range(3):
        try:
            with urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "research"}), timeout=40) as r:
                return json.load(r)
        except Exception as e:  # network hiccup: brief pause, then retry
            print("retry", attempt, e, file=sys.stderr)
            time.sleep(3)
    raise SystemExit("failed: " + url)

seen = {}
for term in TERMS:
    page = 0
    while True:
        d = get({"search": term, "limit": 100, "page": page, "sortBy": "new_posting_date"})
        res = d.get("results", [])
        stop = False
        for j in res:
            created = (j.get("metadata") or {}).get("newPostingDate") or (j.get("metadata") or {}).get("createdAt", "")
            if created and created[:10] < "2026-09-14":
                stop = True
            j["_term"] = term
            seen.setdefault(j["uuid"], j)
        print(term, page, len(res), d.get("total"), file=sys.stderr)
        if stop or len(res) < 100 or page >= 15:
            break
        page += 1
        time.sleep(0.5)

(OUT / "raw.json").write_text(json.dumps(list(seen.values())), encoding="utf-8")
print("unique uuids:", len(seen))
