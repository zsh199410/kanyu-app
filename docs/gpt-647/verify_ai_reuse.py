"""Replay only reviewed runtime/cache changes; native compile and device inference are separate."""
from pathlib import Path
import subprocess, json
root=Path(__file__).resolve().parents[2]
base="4d37c1df41dce8dad4945cab5fe9d4579c44356f"
def old(path):
    return subprocess.check_output(["git","show",base+":"+path],cwd=root)
patches=json.loads((root/"docs/gpt-647/ai-reuse-contract.json").read_text())
expected_paths={"Packages/KanyuQwenKit/Sources/KanyuQwenKit/QwenEngine.swift","Sources/AutomaticLocalAIQueue.swift","Sources/AutoModuleAIPanel.swift","Sources/AutoTopicAIPanel.swift"}
assert {p["path"] for p in patches}==expected_paths
for path in expected_paths:
    expected=old(path).decode("utf-8")
    for p in patches:
        if p["path"]==path:
            assert expected.count(p["before"])==1,path
            expected=expected.replace(p["before"],p["after"])
    assert (root/path).read_text()==expected,path
runtime=(root/"Packages/KanyuQwenKit/Sources/KanyuQwenKit/QwenEngine.swift").read_text()
for token in ["filesMatch(dir, m, hash: true)","warmModel: ModelContainer?","45_000_000_000","discardWarmModel()","isLowPowerModeEnabled","ChatSession(model"]:
    assert token in runtime,token
queue=(root/"Sources/AutomaticLocalAIQueue.swift").read_text()
for token in ["SHA256.hash(data: bytes)","cacheLifetime: TimeInterval = 120","cacheLimit = 16","LocalAISelection.validate(raw, facts: facts)","Task.checkCancellation()"]:
    assert token in queue,token
for path in ["Sources/LocalAIContracts.swift","Sources/AskModule.swift",".github/workflows/build.yml","Packages/KanyuQwenKit/Sources/KanyuQwenKit/QwenManifest.swift"]:
    assert (root/path).read_bytes()==old(path),path
print("PASS: exact runtime reuse contract, preserved full verification and local-only cache; static only")

# Only the appended archive navigation patch may extend the previous UI contracts.
archive_prior=json.loads(subprocess.check_output(["git","show","4ae25559fb7a0b43ba6bc8e37b721467e11e34ab:design/ui-patches-v6.json"],cwd=root))
archive_current=json.loads((root/"design/ui-patches-v6.json").read_text())
assert len(archive_prior)==259 and archive_current[:259]==archive_prior and len(archive_current)==260
