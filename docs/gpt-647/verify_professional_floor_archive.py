"""Exact floor archive integration and verified smoke-test source identity."""
import json, subprocess
from pathlib import Path
root=Path(__file__).resolve().parents[2]
base="4c6b9d821a99bfcd4345fa3894bb16667ec8ace5"
def old(path):
    return subprocess.check_output(["git","show",base+":"+path],cwd=root)
patches=json.loads((root/"docs/gpt-647/professional-floor-archive-contract.json").read_text())
path="Sources/FloorPlanOverlayView.swift"
expected=old(path).decode()
for p in patches:
    assert p["path"]==path
    assert expected.count(p["before"])==1
    expected=expected.replace(p["before"],p["after"])
assert (root/path).read_text()==expected
for path,sha in {"Sources/ProfessionalFloorArchive.swift":"80cbd61281392d1d5affda0d2a4c485992f72c6c","docs/gpt-647/ProfessionalFloorArchiveSmoke.swift":"30cd2abaf273b7662a741c44034d6f513c0c2565"}.items():
    assert subprocess.check_output(["git","hash-object",path],cwd=root,text=True).strip()==sha,path
changed=set(subprocess.check_output(["git","diff","--name-only",base,"HEAD"],cwd=root,text=True).splitlines())
assert changed=={"Sources/FloorPlanOverlayView.swift","Sources/ProfessionalFloorArchive.swift","docs/gpt-647/ProfessionalFloorArchiveSmoke.swift","docs/gpt-647/professional-floor-archive-contract.json","docs/gpt-647/verify_professional_floor_archive.py",".github/workflows/professional-workbench-validation.yml"},changed
for path in ["Sources/KanyuApp.swift","Sources/CompassModule.swift","Sources/ProfessionalWorkbenchView.swift","Sources/LocalAIContracts.swift","project.yml",".github/workflows/build.yml"]:
    assert (root/path).read_bytes()==old(path),path
print("PASS exact floor archive integration and tested Swift core identity")
