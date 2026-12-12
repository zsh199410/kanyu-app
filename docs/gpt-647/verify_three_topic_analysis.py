"""Exact integration and independently compiled source identity; native UI remains separately tested."""
from pathlib import Path
import json, subprocess
root=Path(__file__).resolve().parents[2]
base="331cd45019973978d5826faff228519d2390af97"
def old(path):
    return subprocess.check_output(["git","show",base+":"+path],cwd=root)
for path,count in [("docs/gpt-647/evidence-archive-contract.json",1),("docs/gpt-647/ai-reuse-contract.json",2)]:
    previous=json.loads(old(path))
    current=json.loads((root/path).read_text())
    assert current[:len(previous)]==previous and len(current)==len(previous)+count,path
    for source in {p["path"] for p in current[len(previous):]}:
        expected=old(source).decode("utf-8")
        for p in current[len(previous):]:
            if p["path"]==source:
                assert expected.count(p["before"])==1,source
                expected=expected.replace(p["before"],p["after"])
        assert (root/source).read_text()==expected,source
for path,sha in {"Sources/ThreeTopicAnalysis.swift":"da3bc44a38a40a58d2fcd4b567d23a9fe68ac27a","docs/gpt-647/ThreeTopicSmoke.swift":"1427c793fb3855c6dc8f84e848170201a972f67c"}.items():
    assert subprocess.check_output(["git","hash-object",path],cwd=root,text=True).strip()==sha,path
for path in ["Sources/AskModule.swift","Sources/LocalAIContracts.swift","Sources/ClassicsModule.swift","design/ui-patches-v6.json",".github/workflows/build.yml"]:
    assert (root/path).read_bytes()==old(path),path
print("PASS topic evidence integration, stale task entry guard and tested source identity")
