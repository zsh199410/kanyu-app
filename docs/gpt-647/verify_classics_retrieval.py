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
    expected=prior.replace(p["before"],p["after"])
    for extra in json.loads((root/"docs/gpt-647/evidence-archive-contract.json").read_text()):
        if extra["path"]==p["path"]:
            assert expected.count(extra["before"])==1
            expected=expected.replace(extra["before"],extra["after"])
    assert (root/p["path"]).read_text()==expected
for path in ["Sources/ClassicsModule.swift","Sources/LocalAIContracts.swift","Sources/AskModule.swift",".github/workflows/build.yml"]:
    assert (root/path).read_bytes()==old(path),path
view=(root/"Sources/LocalClassicsResearchView.swift").read_text()
for token in ['status == "included"', "line.orig", "line.baihua", "line.note", "book.sourceURL", "ClassicRetrievalIndex.search", "AutoModuleAIPanel", "reportEvidence: report"]:
    assert token in view,token
assert "URLSession" not in view
print("PASS exact integration, original corpus unchanged, no new remote retrieval")

# Only the appended archive navigation patch may extend the previous UI contracts.
archive_prior=json.loads(subprocess.check_output(["git","show","4ae25559fb7a0b43ba6bc8e37b721467e11e34ab:design/ui-patches-v6.json"],cwd=root))
archive_current=json.loads((root/"design/ui-patches-v6.json").read_text())
assert len(archive_prior)==259 and archive_current[:259]==archive_prior and len(archive_current)==260
