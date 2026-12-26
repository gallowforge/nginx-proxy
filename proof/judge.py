"""usage: judge.py <dir of one cell> <green|expired>
green:   no failure and no error. expired: at least one failure, and every failure says that the certificate has expired."""
import collections, glob, json, sys
import xml.etree.ElementTree as ET
d, want = sys.argv[1:]
res, why = {}, {}
files = sorted(glob.glob(d + "/*.xml"))
assert len(files) == 3, files
for f in files:
    for c in ET.parse(f).getroot().iter("testcase"):
        n = c.get("classname") + "::" + c.get("name")
        assert n not in res, n
        k = "passed"
        for t in ("failure", "error", "skipped"):
            e = c.find(t)
            if e is not None:
                k = {"failure": "failed", "error": "error", "skipped": "skipped"}[t]
                why[n] = (e.get("message") or "") + (e.text or "")
        res[n] = k
bad = [n for n, k in res.items() if k in ("failed", "error")]
other = [n for n in bad if "certificate has expired" not in why[n]]
print(json.dumps({"tests": len(res), **collections.Counter(res.values()), "failed with 'certificate has expired'": len(bad) - len(other), "failed for another reason": other}, indent=1))
for n in other:
    print("----", n, "\n", why[n][:3000])
json.dump({"results": res, "expired": sorted(set(bad) - set(other))}, open(d + "/result.json", "w"), indent=1)
ok = (not bad) if want == "green" else (bool(bad) and not other)
print("as expected" if ok else "NOT as expected")
sys.exit(not ok)
