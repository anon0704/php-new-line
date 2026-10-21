"""Filter, de-duplicate and count duties/tools in accounts-staff job ads.

Usage: python -I analyse.py <data_dir>   (reads raw.json, writes summary.json and examples.json)
"""
import hashlib, html, json, re, sys
from collections import Counter, defaultdict
from pathlib import Path

D = Path(sys.argv[1])
raw = json.loads((D / "raw.json").read_text(encoding="utf-8"))
SINCE = "2026-09-14"  # 30 days to 14 Oct 2026

TITLE_OK = re.compile(r"\b(accounts?|accounting|finance)\s*(&\s*admin\s*)?(executive|assistant|officer|clerk|associate|admin|administrator|cum)\b|book\s*-?keep|\baccounts?\s+(payable|receivable)|\b(ap|ar)\s+(executive|assistant|officer|clerk)\b|\bfull[- ]set accountant", re.I)
TITLE_BAD = re.compile(r"\b(sales|business development|key account|client account|account manager|account director|audit|tax (manager|senior)|manager|director|head|controller|cfo|intern|trainee|analyst|senior accountant)\b", re.I)
AGENCY = re.compile(r"recruit|staffing|manpower|personnel|human ?resource|consult|talent|search|placement|outsourc|employment|career", re.I)

def text(j):
    t = html.unescape(re.sub(r"<[^>]+>", " ", j.get("description") or ""))
    return re.sub(r"\s+", " ", t).lower()

def posted(j):
    m = j.get("metadata") or {}
    return (m.get("newPostingDate") or m.get("originalPostingDate") or m.get("createdAt") or "")[:10]

kept, dropped = [], Counter()
for j in raw:
    t = j.get("title") or ""
    if posted(j) < SINCE: dropped["older"] += 1; continue
    if not TITLE_OK.search(t) or TITLE_BAD.search(t): dropped["title"] += 1; continue
    if (j.get("address") or {}).get("isOverseas"): dropped["overseas"] += 1; continue
    if re.search(r"account (executive|assistant)", t, re.I):
        tx = text(j)
        if re.search(r"sales target|new business|prospect|business development|cold call", tx) or not re.search(r"reconcil|ledger|accounts payable|accounts receivable|bookkeep|gst", tx):
            dropped["sales-type account title"] += 1; continue
    kept.append(j)

# de-duplicate: same advertiser + same normalised title = one vacancy (reposts); then identical text across advertisers
by_key = {}
for j in kept:
    uen = (j.get("postedCompany") or {}).get("uen", "")
    key = (uen, re.sub(r"[^a-z]", "", (j.get("title") or "").lower()))
    if key not in by_key or posted(j) > posted(by_key[key]):
        by_key[key] = j
dedup, seen_hash = [], set()
for j in by_key.values():
    h = hashlib.md5(text(j)[:1500].encode()).hexdigest()
    if h in seen_hash: continue
    seen_hash.add(h); dedup.append(j)

def is_agency(j):
    pc = j.get("postedCompany") or {}
    ssic = str(pc.get("ssicCode2020") or pc.get("ssicCode") or "")
    return bool(j.get("hiringCompany")) or bool((j.get("metadata") or {}).get("isPostedOnBehalf")) or ssic.startswith("783") or ssic.startswith("781") or bool(AGENCY.search(pc.get("name") or ""))

direct = [j for j in dedup if not is_agency(j)]

DUTIES = {
    "Accounts payable / supplier invoices & payments": r"accounts? payable|\bap\b|supplier (invoice|payment)|vendor (invoice|payment)|payment voucher|process(ing)? payments?",
    "Accounts receivable / billing": r"accounts? receivable|\bar\b|billing|issue (sales )?invoices?|invoicing|prepare (sales )?invoices?",
    "Chasing overdue payments / collections": r"collection|overdue|follow[- ]?up (on|with) (payment|outstanding|customer|client|debtor)|debtors?|credit control|outstanding (payment|invoice)|ageing",
    "Bank reconciliation": r"bank rec|reconcil\w* (of )?(the )?bank|bank statement",
    "Any reconciliation (bank, supplier, GL, intercompany)": r"reconcil",
    "Month-end / year-end closing": r"month[- ]end|monthly clos|year[- ]end|closing of accounts|clos(e|ing) the books|financial close",
    "Full set of accounts / general ledger": r"full set|general ledger|\bgl\b|journal entr|ledger",
    "GST returns / tax": r"\bgst\b|tax (filing|return|computation|compliance)|corporate tax|iras|withholding",
    "Payroll / CPF": r"payroll|\bcpf\b|salar(y|ies) (processing|computation)",
    "Expense claims / petty cash": r"(expense|staff) claims?|petty cash|reimbursement",
    "Data entry / keying in transactions": r"data entry|key[- ]?in|keying|enter (all )?(transactions|invoices|data)|record(ing)? (of )?(daily )?transactions|posting of",
    "Management / financial reports": r"management (account|report)|financial (report|statement)|monthly report|p&l|profit and loss|balance sheet",
    "Audit support / auditors": r"\baudit",
    "Inventory / stock / costing": r"inventory|stock (take|count|reconcil|record)|costing",
    "Cash flow / forecasting / budget": r"cash ?flow|forecast|budget",
    "General admin duties": r"administrative|admin duties|admin support|clerical",
    "HR / office admin as well": r"\bhr\b|human resource|leave record|office admin",
    "Purchase orders / procurement / DO matching": r"purchase order|\bpos?\b|procure|delivery orders?|3[- ]way match|three[- ]way",
    "Fixed assets": r"fixed asset",
}
SIGNALS = {
    "Asks to improve / streamline processes": r"improv\w* (the )?(process|workflow|system|efficien)|streamlin|process improvement|enhance (process|efficien)",
    "Mentions automation / digitalisation": r"automat(e|es|ion|ing|ed)\b|digitali[sz]|digital transformation|\bai\b|\brpa\b",
    "Mentions system migration / implementation": r"(system|software|erp) (implementation|migration|upgrade)|implement (a |the |new )?(system|erp|software)|migrat",
    "Mentions backlog / catch-up / clean-up": r"backlog|catch[- ]up|clean[- ]?up|outstanding (accounts|records|entries)",
    "Mentions manual work explicitly": r"\bmanual",
    "Handles Excel / spreadsheets": r"excel|spreadsheet|vlookup|pivot",
}
TOOLS = {k: r"\b" + v + r"\b" for k, v in {
    "Excel": "excel", "Xero": "xero", "QuickBooks": "quick ?books|qbo", "MYOB / ABSS": "myob|abss", "SAP": "sap",
    "Oracle / NetSuite": "oracle|netsuite", "AutoCount": "autocount|auto count", "SQL Accounting": "sql account(ing)?",
    "Million": "million accounting", "Sage": "sage", "MS Dynamics": "dynamics|navision", "Odoo": "odoo", "Zoho": "zoho",
    "Any 'accounting software' wording": "accounting (software|system|package)"}.items()}

def count(rows, patterns):
    c = Counter(); ex = defaultdict(list)
    for j in rows:
        t = text(j)
        for k, p in patterns.items():
            m = re.search(p, t)
            if m:
                c[k] += 1
                if len(ex[k]) < 3:
                    s = max(0, m.start() - 90); ex[k].append(t[s:m.end() + 90])
    return c, ex

def size(j):
    n = (j.get("postedCompany") or {}).get("employeeCount")
    if n is None: return "not shown"
    try: n = int(n)
    except: return str(n)
    return "under 10" if n < 10 else "10-49" if n < 50 else "50-199" if n < 200 else "200+"

def industry(j):
    return ((j.get("postedCompany") or {}).get("ssicDescription2020") or "unknown")[:60]

dc, dex = count(direct, DUTIES)
sc, sex = count(direct, SIGNALS)
tc, _ = count(direct, TOOLS)
small = [j for j in direct if size(j) in ("under 10", "10-49", "50-199")]
sdc, _ = count(small, DUTIES)
ssc, _ = count(small, SIGNALS)
summary = {
    "window": f"{SINCE} to 2026-10-14", "raw_unique_ads": len(raw), "dropped": dropped, "kept_title_and_date": len(kept),
    "after_dedup": len(dedup), "agency_ads_removed": len(dedup) - len(direct), "direct_employer_ads": len(direct),
    "distinct_direct_employers": len({(j.get('postedCompany') or {}).get('uen') for j in direct}),
    "sizes": Counter(size(j) for j in direct), "top_industries": Counter(industry(j) for j in direct).most_common(12),
    "duties": dc.most_common(), "signals": sc.most_common(), "tools": tc.most_common(),
    "small_employers_n": len(small), "small_duties": sdc.most_common(), "small_signals": ssc.most_common(),
    "salary_min_median": sorted([(j.get('salary') or {}).get('minimum') or 0 for j in direct])[len(direct)//2],
    "salary_max_median": sorted([(j.get('salary') or {}).get('maximum') or 0 for j in direct])[len(direct)//2],
    "titles": Counter(re.sub(r"\s+", " ", (j.get('title') or '').lower()) for j in direct).most_common(15),
}
(D / "summary.json").write_text(json.dumps(summary, indent=1, default=str), encoding="utf-8")
(D / "examples.json").write_text(json.dumps({"duties": dex, "signals": sex}, indent=1), encoding="utf-8")
print(json.dumps(summary, indent=1, default=str))
