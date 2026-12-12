"""Verify exact UI integration and preserve original corpus and engine contracts."""
from pathlib import Path
import json, subprocess
root=Path(__file__).resolve().parents[2]
base="5916ae4600b01a347d324b159da4e3a4ece10932"
def old(path):
    return subprocess.check_output(["git","show",base+":"+path],cwd=root)
patches=json.loads((root/"docs/gpt-647/classics-retrieval-contract.json").read_text())
assert {p["path"] for p in patches}=={"Sources/LocalAIControlCenter.swift","Sources/ThreeScopeWorkbench.swift"}
for p in patches:
    prior=old(p["path"]).decode("utf-8")
    assert prior.count(p["before"])==1
    assert (root/p["path"]).read_text()==prior.replace(p["before"],p["after"])
for path in ["Sources/ClassicsModule.swift","Sources/LocalAIContracts.swift","Sources/AskModule.swift","design/ui-patches-v6.json",".github/workflows/build.yml"]:
    assert (root/path).read_bytes()==old(path),path
view=(root/"Sources/LocalClassicsResearchView.swift").read_text()
for token in ['status == "included"', "line.orig", "line.baihua", "line.note", "book.sourceURL", "ClassicRetrievalIndex.search", "AutoModuleAIPanel", "reportEvidence: report"]:
    assert token in view,token
assert "URLSession" not in view
print("PASS exact integration, original corpus unchanged, no new remote retrieval")
