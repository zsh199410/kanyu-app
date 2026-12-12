"""Protect previous native engines and check exact period workbench insertion."""
import json, subprocess
from pathlib import Path
root=Path(__file__).resolve().parents[2]
base="b2ef60b93afeda7893a25a9b9109dba9c49c13b7"
def old(path):
    return subprocess.check_output(["git","show",base+":"+path],cwd=root)
patches=json.loads((root/"docs/gpt-647/professional-ziwei-period-contract.json").read_text())
path="Sources/ProfessionalWorkbenchView.swift"
expected=old(path).decode()
for p in patches:
    assert p["path"]==path
    assert expected.count(p["before"])==1
    expected=expected.replace(p["before"],p["after"])
assert (root/path).read_text()==expected
changed=set(subprocess.check_output(["git","diff","--name-only",base,"HEAD"],cwd=root,text=True).splitlines())
assert changed=={"Sources/ProfessionalWorkbenchView.swift","Sources/ProfessionalZiweiPeriodEvidence.swift","ProfessionalTests/ProfessionalZiweiPeriodTests.swift","docs/gpt-647/professional-ziwei-period-contract.json","docs/gpt-647/verify_professional_ziwei_period.py",".github/workflows/professional-workbench-validation.yml"},changed
for path in ["Sources/ZiweiModule.swift","Sources/InterpretModule.swift","Sources/BaziModule.swift","Sources/QimenModule.swift","Sources/KanyuApp.swift","project.yml","design/ui-patches-v6.json",".github/workflows/build.yml"]:
    assert (root/path).read_bytes()==old(path),path
print("PASS exact native period evidence integration; native tests separate")
