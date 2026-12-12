"""Source contract for the automatic module integration. Native tests remain mandatory."""
from pathlib import Path
import subprocess, json
root=Path(__file__).resolve().parents[2]
base="1a6c677f10973fa33d5662fd9cee81a7806734df"
def old(path):
    return subprocess.check_output(["git","show",base+":"+path],cwd=root)
contracts=json.loads((root/"design/ui-patches-v6.json").read_text())
prior=json.loads(old("design/ui-patches-v6.json"))
assert len(prior)==233 and contracts[:233]==prior and len(contracts)==260
for path in {p["path"] for p in contracts[233:]}:
    expected=old(path).decode("utf-8")
    for p in contracts[233:]:
        if p["path"]==path:
            assert expected.count(p["before"])==p["count"],path
            expected=expected.replace(p["before"],p["after"])
    assert (root/path).read_text()==expected,path
s=(root/"Sources/AutoModuleAIPanel.swift").read_text()
for token in ["controller.enabled && automatic","phase == .active","request == current","!Task.isCancelled","LocalAISelection.validate(raw, facts: boundedFacts)","QwenLocalProvider()","AppleLocalAIProvider()",".task(id: current)","Task.sleep"]:
    assert token in s,token
for token in ["URLSession","LocalAIHistory(",".install(",".submit(","ForecastStore"]:
    assert token not in s,token
for path in ["Sources/LocalAIContracts.swift","Sources/AskModule.swift","Sources/QwenModelPanel.swift",".github/workflows/build.yml"]:
    assert (root/path).read_bytes()==old(path),path
print("PASS: exact module UI patch replay, prior contracts, original engines and AI privacy guards; static only")

prior_batch=json.loads(subprocess.check_output(["git","show","28e161882071cdb5d2555d898a46d1bb0734940d:design/ui-patches-v6.json"],cwd=root))
assert len(prior_batch)==252 and contracts[:252]==prior_batch
for path in ["Sources/AutoModuleAIPanel.swift","Sources/AutoTopicAIPanel.swift"]:
    source=(root/path).read_text()
    for token in ["AutomaticLocalAIQueue.shared.acquire()","defer { AutomaticLocalAIQueue.shared.release() }","AutomaticLocalAIQueue.bounded(question: question","LocalAISelection.validate(raw, facts: boundedFacts)"]:
        assert token in source,(path,token)
queue=(root/"Sources/AutomaticLocalAIQueue.swift").read_text()
for token in ["while occupied","Task.checkCancellation()","prompt.utf8.count <= 8000","facts.prefix(32)"]:
    assert token in queue,token
print("PASS: shared automatic inference scheduling and bounded original-fact inputs; static only")

# Qwen runtime change is verified separately by exact patch replay.

last=json.loads(subprocess.check_output(["git","show","4ae25559fb7a0b43ba6bc8e37b721467e11e34ab:design/ui-patches-v6.json"],cwd=root))
assert len(last)==259 and contracts[:259]==last
