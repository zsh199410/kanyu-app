"""Exact integration and privacy smoke check; not a native runtime test."""
from pathlib import Path
import subprocess
root=Path(__file__).resolve().parents[2]
base="d577dde8ce0b1c21ef7a3cf7fd89da92e5f987c2"
def old(path):
    return subprocess.check_output(["git","show",base+":"+path],cwd=root)
path="Sources/V6ReadingViews.swift"
before=old(path)
anchor=b"                        if items.isEmpty {"
assert before.count(anchor)==1
assert (root/path).read_bytes()==before.replace(anchor,b"                        AutoTopicAIPanel(person: person, topic: topic)\n"+anchor)
for path in ["Sources/LocalAIContracts.swift","Sources/AskModule.swift","Sources/QwenModelPanel.swift","Packages/KanyuQwenKit/Sources/KanyuQwenKit/QwenEngine.swift","design/ui-patches-v6.json",".github/workflows/build.yml"]:
    assert (root/path).read_bytes()==old(path),path
s=(root/"Sources/AutoTopicAIPanel.swift").read_text()
for token in ["controller.enabled && automatic","scenePhase == .active","snapshot.ownerID == current.person.id","request == current","!Task.isCancelled","LocalAISelection.validate(raw, facts: snapshot.facts)","[QwenLocalProvider(), AppleLocalAIProvider()]","current.topic == .wellbeing ? .bazi : .cross",".task(id: current)"]:
    assert token in s,token
for token in ["URLSession","LocalAIHistory(",".install(",".submit(",".append(record","ForecastStore"]:
    assert token not in s,token
print("PASS: automatic topic integration, unchanged engines/manual history, source guards (static only)")
