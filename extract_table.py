"""Table of all test cases: current CP2K master vs. this pull request (outputs in master/ and fix/)."""
import re, pathlib

def last(path, pattern):
    vals = [l.split()[-1] for l in path.read_text().splitlines() if re.search(pattern, l)]
    return vals[-1] if vals else None

rows = ["| Input | Quantity | Current CP2K master | This PR | Difference | Wall time master / PR (s) |",
        "|---|---|---|---|---|---|"]
for name in pathlib.Path("all.txt").read_text().split():
    m, f = pathlib.Path("master", name + ".out"), pathlib.Path("fix", name + ".out")
    tm = last(m, r"^ *CP2K  "); tf = last(f, r"^ *CP2K  ")
    if name.startswith("rpa"):
        quantities = [("E^EXX (Ha)", r"Exact exchange energy E\^EXX"), ("E_c^RPA (Ha)", r"RPA correlation energy E_c\^RPA")]
    else:
        quantities = [("G0W0 indirect gap (eV)", r"G0W0 indirect band gap"), ("G0W0 direct gap (eV)", r"G0W0 direct band gap")]
    for label, pat in quantities:
        a, b = last(m, pat), last(f, pat)
        rows.append(f"| {name} | {label} | {a} | {b} | {float(b) - float(a):+.3e} | {float(tm):.0f} / {float(tf):.0f} |")
pathlib.Path("table_all_test_cases.md").write_text("\n".join(rows) + "\n")
print("\n".join(rows))
