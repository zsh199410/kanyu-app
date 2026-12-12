import json, subprocess
from pathlib import Path
root=Path(__file__).resolve().parents[2]
base="cf42c0dac75a531f2a5038d7dae347b735de82b1"
patches=json.loads((root/"docs/gpt-647/floor-measure-followup-contract.json").read_text())
paths={"Sources/ThreeScopeAudit.swift","Sources/ThreeTopicAnalysisView.swift","Sources/FloorPlanOverlayView.swift"}
assert {p["path"] for p in patches}==paths
for path in paths:
    old=subprocess.check_output(["git","show",base+":"+path],cwd=root).decode()
    for p in patches:
        if p["path"]==path:
            assert old.count(p["before"])==1
            old=old.replace(p["before"],p["after"])
    assert (root/path).read_text()==old,path
changed=set(subprocess.check_output(["git","diff","--name-only",base,"HEAD"],cwd=root,text=True).splitlines())
assert changed==paths|{"Sources/ProfessionalFloorMeasureMath.swift","Sources/ProfessionalFloorMeasureView.swift","docs/gpt-647/ProfessionalFloorMeasureSmoke.swift","docs/gpt-647/floor-measure-followup-contract.json","docs/gpt-647/verify_floor_measure_followup.py",".github/workflows/narrative-followup.yml"},changed
print("PASS exact floor measure and audit compiler fix; original engines unchanged")
