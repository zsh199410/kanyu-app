"""Exact follow-up: stale context, floor alignment, AI opt-in; preserve original engines."""
import json, subprocess
from pathlib import Path
root=Path(__file__).resolve().parents[2]
base="6a62b0c6a46f043f853934913029e2334fb43177"
def old(path):
    return subprocess.check_output(["git","show",base+":"+path],cwd=root)
patches=json.loads((root/"docs/gpt-647/professional-four-track-safety.json").read_text())
paths={"Sources/ProfessionalWorkbenchView.swift","Sources/FloorPlanOverlayView.swift","Sources/ProfessionalSiteDateFilters.swift","Sources/ProfessionalDeepAnalysisView.swift"}
assert {p["path"] for p in patches}==paths
for path in paths:
    expected=old(path).decode()
    for p in patches:
        if p["path"]==path:
            assert expected.count(p["before"])==1,path
            expected=expected.replace(p["before"],p["after"])
    assert (root/path).read_text()==expected,path
changed=set(subprocess.check_output(["git","diff","--name-only",base,"HEAD"],cwd=root,text=True).splitlines())
assert changed==paths|{"docs/gpt-647/professional-four-track-safety.json","docs/gpt-647/verify_professional_four_track_safety.py",".github/workflows/professional-workbench-validation.yml"},changed
for path in ["Sources/KanyuApp.swift","Sources/CompassModule.swift","Sources/HomeTabs.swift","Sources/LocalAIContracts.swift","Sources/AutomaticLocalAIQueue.swift","project.yml",".github/workflows/build.yml"]:
    assert (root/path).read_bytes()==old(path),path
print("PASS exact context and floor receipt safeguards")
