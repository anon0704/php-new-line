"""Cross-counts on the de-duplicated direct-employer ads. Usage: python -I cross.py <analyse.py> <data_dir>"""
import importlib.util, sys, re, json, collections
spec = importlib.util.spec_from_file_location("a", sys.argv[1]); sys.argv = [sys.argv[1], sys.argv[2]]
import io, contextlib
with contextlib.redirect_stdout(io.StringIO()):
    a = importlib.util.module_from_spec(spec); spec.loader.exec_module(a)
rows = a.direct; T = [a.text(j) for j in rows]
def has(t, k, P=a.DUTIES): return re.search(P[k], t) is not None
imp = [t for t in T if re.search(a.SIGNALS["Asks to improve / streamline processes"], t) or re.search(a.SIGNALS["Mentions automation / digitalisation"], t)]
print("improve OR automation:", len(imp), "of", len(T))
chain = ["Accounts payable / supplier invoices & payments", "Accounts receivable / billing", "Any reconciliation (bank, supplier, GL, intercompany)", "Month-end / year-end closing"]
print("AP+AR+recon+month-end all four:", sum(all(has(t,k) for k in chain) for t in T))
print("AP and recon:", sum(has(t,chain[0]) and has(t,chain[2]) for t in T))
print("AR and collections:", sum(has(t,chain[1]) and has(t,"Chasing overdue payments / collections") for t in T))
named = [t for t in T if any(re.search(a.TOOLS[k], t) for k in a.TOOLS if k not in ("Excel","Any 'accounting software' wording"))]
print("ads naming a specific accounting package:", len(named))
print("cum admin / admin in title:", sum(bool(re.search(r"admin", j.get("title") or "", re.I)) for j in rows))
print("ads with no size shown:", sum(a.size(j)=="not shown" for j in rows))
# anonymised improvement snippets
ex = []
for t in imp:
    m = re.search(a.SIGNALS["Asks to improve / streamline processes"]+"|"+a.SIGNALS["Mentions automation / digitalisation"], t)
    ex.append(t[max(0,m.start()-110):m.end()+110])
json.dump(ex, open(sys.argv[1]+"/improve_snippets.json","w",encoding="utf-8"), indent=1)
print("\n".join(ex[:14]))
