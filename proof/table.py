"""usage: table.py <dir with one folder per cell>: one row per cell, and a comparison by test name."""
import collections, glob, json, os, sys
R = {os.path.basename(os.path.dirname(f)): json.load(open(f)) for f in sorted(glob.glob(sys.argv[1] + "/*/result.json"))}
print("| cell | tests | passed | failed | skipped |\n| --- | --- | --- | --- | --- |")
for k, v in R.items():
    c = collections.Counter(v["results"].values())
    print(f"| {k} | {len(v['results'])} | {c['passed']} | {c['failed'] + c['error']} | {c['skipped']} |")
assert len(R) == 8, list(R)
names = {tuple(sorted(v["results"])) for v in R.values()}
print("\nsame test names in all cells:", len(names) == 1)
exp = {k: v["expired"] for k, v in R.items() if v["expired"]}
print("cells with expiry failures:", list(exp))
sets = {tuple(v) for v in exp.values()}
print("same failing tests in those cells:", len(sets) == 1)
f = list(sets)[0]
print("those tests pass in every other cell:", all(R[k]["results"][n] == "passed" for k in R if k not in exp for n in f))
per = collections.Counter(n.split("::")[0] for n in f)
print(f"\n{len(f)} tests in {len(per)} files:")
for k, v in sorted(per.items()): print(f"  {k}: {v}")
sys.exit(not (len(names) == 1 and len(sets) == 1))
