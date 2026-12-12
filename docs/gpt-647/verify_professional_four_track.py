"""Exact four-track integration: protected native engine and original report/model contracts."""
import json, subprocess
from pathlib import Path
root=Path(__file__).resolve().parents[2]
base="5616de4ff575a1da23ceeb53264214b296c14a09"
def old(path):
    return subprocess.check_output(["git","show",base+":"+path],cwd=root)
patches=json.loads((root/"docs/gpt-647/professional-four-track-contract.json").read_text())
assert {p["path"] for p in patches}=={"Sources/ProfessionalWorkbenchView.swift","Sources/FloorPlanOverlayView.swift"}
for path in {p["path"] for p in patches}:
    expected=old(path).decode()
    for p in patches:
        if p["path"]==path:
            assert expected.count(p["before"])==1,path
            expected=expected.replace(p["before"],p["after"])
    assert (root/path).read_text()==expected,path
changed=set(subprocess.check_output(["git","diff","--name-only",base,"HEAD"],cwd=root,text=True).splitlines())
assert changed=={"Sources/ProfessionalWorkbenchView.swift","Sources/FloorPlanOverlayView.swift","Sources/ProfessionalSiteDateFilters.swift","Sources/ProfessionalDeepAnalysisView.swift","ProfessionalTests/ProfessionalSiteDateFilterTests.swift","docs/gpt-647/professional-four-track-contract.json","docs/gpt-647/verify_professional_four_track.py",".github/workflows/professional-workbench-validation.yml"},changed
for path in ["Sources/KanyuApp.swift","Sources/CompassModule.swift","Sources/BaziModule.swift","Sources/ZiweiModule.swift","Sources/QimenModule.swift","Sources/HomeTabs.swift","Sources/LocalAIContracts.swift","Sources/AutomaticLocalAIQueue.swift","project.yml","design/ui-patches-v6.json",".github/workflows/build.yml"]:
    assert (root/path).read_bytes()==old(path),path
print("PASS exact four-track workbench changes; original engines and local model contract unchanged")
