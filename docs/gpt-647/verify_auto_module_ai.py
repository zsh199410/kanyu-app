"""Source contract for the automatic module integration. Native tests remain mandatory."""
from pathlib import Path
import subprocess, json
root=Path(__file__).resolve().parents[2]
base="1a6c677f10973fa33d5662fd9cee81a7806734df"
def old(path):
    return subprocess.check_output(["git","show",base+":"+path],cwd=root)
contracts=json.loads((root/"design/ui-patches-v6.json").read_text())
prior=json.loads(old("design/ui-patches-v6.json"))
assert len(prior)==233 and contracts[:233]==prior and len(contracts)==252
for path in {p["path"] for p in contracts[233:]}:
    expected=old(path).decode("utf-8")
    for p in contracts[233:]:
        if p["path"]==path:
            assert expected.count(p["before"])==p["count"],path
            expected=expected.replace(p["before"],p["after"])
    assert (root/path).read_text()==expected,path
s=(root/"Sources/AutoModuleAIPanel.swift").read_text()
for token in ["controller.enabled && automatic","phase == .active","request == current","!Task.isCancelled","LocalAISelection.validate(raw, facts: current.facts)","QwenLocalProvider()","AppleLocalAIProvider()",".task(id: current)","Task.sleep"]:
    assert token in s,token
for token in ["URLSession","LocalAIHistory(",".install(",".submit(","ForecastStore"]:
    assert token not in s,token
for path in ["Sources/LocalAIContracts.swift","Sources/AskModule.swift","Sources/QwenModelPanel.swift","Packages/KanyuQwenKit/Sources/KanyuQwenKit/QwenEngine.swift",".github/workflows/build.yml"]:
    assert (root/path).read_bytes()==old(path),path
print("PASS: exact module UI patch replay, prior contracts, original engines and AI privacy guards; static only")
