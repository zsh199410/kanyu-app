"""Exact workbench integration and main-actor test fix; native engines protected."""
import json, subprocess
from pathlib import Path
root=Path(__file__).resolve().parents[2]
base="bb5a4cc540817495691eaac8f1848ad2776c5e21"
def old(path):
    return subprocess.check_output(["git","show",base+":"+path],cwd=root)
patches=json.loads((root/"docs/gpt-647/professional-qimen-subject-contract.json").read_text())
assert {p["path"] for p in patches}=={"ProfessionalTests/ProfessionalEvidenceIntegrationTests.swift","Sources/ProfessionalWorkbenchView.swift"}
for path in {p["path"] for p in patches}:
    expected=old(path).decode()
    for p in patches:
        if p["path"]==path:
            assert expected.count(p["before"])==1
            expected=expected.replace(p["before"],p["after"])
    assert (root/path).read_text()==expected,path
changed=set(subprocess.check_output(["git","diff","--name-only",base,"HEAD"],cwd=root,text=True).splitlines())
assert changed=={"ProfessionalTests/ProfessionalEvidenceIntegrationTests.swift","Sources/ProfessionalWorkbenchView.swift","Sources/ProfessionalQimenSubjectEvidence.swift","ProfessionalTests/ProfessionalQimenSubjectTests.swift","docs/gpt-647/professional-qimen-subject-contract.json","docs/gpt-647/verify_professional_qimen_subject.py",".github/workflows/professional-workbench-validation.yml"},changed
for path in ["Sources/QimenModule.swift","Sources/ZiweiModule.swift","Sources/BaziModule.swift","Sources/InterpretModule.swift","Sources/KanyuApp.swift","project.yml","design/ui-patches-v6.json",".github/workflows/build.yml"]:
    assert (root/path).read_bytes()==old(path),path
print("PASS precise Qimen subject workbench integration, test isolation fix, protected engines")
