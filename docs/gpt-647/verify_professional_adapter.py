"""Independent integration scope: exact project additions and unchanged original application source."""
from pathlib import Path
import subprocess
root=Path(__file__).resolve().parents[2]
base="f2e4558ee4b8e6a50c787060879038021d492ca6"
def old(path):
    return subprocess.check_output(["git","show",base+":"+path],cwd=root)
changed=set(subprocess.check_output(["git","diff","--name-only",base,"HEAD"],cwd=root,text=True).splitlines())
assert changed=={"project.yml","Sources/ProfessionalEvidenceAdapter.swift","ProfessionalTests/ProfessionalEvidenceIntegrationTests.swift","docs/gpt-647/verify_professional_adapter.py",".github/workflows/professional-evidence-integration.yml"},changed
project=old("project.yml").decode()
for before,after in [["  ZIPFoundation:\n","  KanyuBaziEvidenceKit:\n    path: Packages/KanyuBaziEvidenceKit\n  KanyuPalaceEvidenceKit:\n    path: Packages/KanyuPalaceEvidenceKit\n  KanyuSiteDateEvidenceKit:\n    path: Packages/KanyuSiteDateEvidenceKit\n  ZIPFoundation:\n"],["      - package: ZIPFoundation\n","      - package: KanyuBaziEvidenceKit\n      - package: KanyuPalaceEvidenceKit\n        product: KanyuZiweiEvidence\n      - package: KanyuPalaceEvidenceKit\n        product: KanyuQimenEvidence\n      - package: KanyuSiteDateEvidenceKit\n      - package: ZIPFoundation\n"],["      - Tests\n    dependencies:\n      - target: Kanyu\n","      - Tests\n      - ProfessionalTests\n    dependencies:\n      - target: Kanyu\n      - package: KanyuBaziEvidenceKit\n      - package: KanyuPalaceEvidenceKit\n        product: KanyuZiweiEvidence\n      - package: KanyuPalaceEvidenceKit\n        product: KanyuQimenEvidence\n      - package: KanyuSiteDateEvidenceKit\n"]]:
    assert project.count(before)==1
    project=project.replace(before,after)
assert (root/"project.yml").read_text()==project
print("PASS exact package registration and unchanged original engine/UI files")
