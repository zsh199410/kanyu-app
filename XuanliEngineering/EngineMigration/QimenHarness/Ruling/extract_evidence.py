import json, sys, hashlib
from pathlib import Path
e=Path(sys.argv[1]); rc=int(sys.argv[2])
rows=[]; dates=[]
for line in (e/"candidate-test.log").read_text(errors="replace").splitlines():
    for tag,dst in [("XL26_CASE ",rows),("XL26_DATE ",dates)]:
        if line.startswith(tag):
            dst.append(json.loads(line[len(tag):]))
for name,data in [("matrix-differences.jsonl",rows),("date-differences.jsonl",dates)]:
    (e/name).write_text("".join(json.dumps(x,ensure_ascii=False,sort_keys=True)+"\n" for x in data))
summary={"xcode_exit":rc,"changed_matrix_cases":len(rows),"changed_unique":len({x["case"] for x in rows}),"changed_fields":sum(len(x["diff"]) for x in rows),"date_cases_with_changes":len(dates),"status":"observed candidate; NOT approved golden"}
(e/"candidate-summary.json").write_text(json.dumps(summary,indent=2))
files=[e/"matrix-differences.jsonl",e/"date-differences.jsonl",e/"candidate-summary.json",e/"candidate-integrity.log"]
(e/"candidate-sha256.txt").write_text("".join(hashlib.sha256(p.read_bytes()).hexdigest()+"  "+p.name+"\n" for p in files))
print(summary)
if rc==0:
    assert len(rows)==len({x["case"] for x in rows})==720
    assert all(x["diff"] and any(d["field"]=="root.hourPalace" for d in x["diff"]) for x in rows)
    assert "XL26_MATRIX total=8640 unchanged=7920 changed=720" in (e/"candidate-test.log").read_text()
