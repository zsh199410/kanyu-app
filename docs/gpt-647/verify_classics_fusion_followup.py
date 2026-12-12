import json, subprocess
from pathlib import Path
root=Path(__file__).resolve().parents[2]
base="d1f3f45af61b3074d7660c2aec4e1b3ad7a7f180"
patches=json.loads((root/"docs/gpt-647/classics-fusion-contract.json").read_text())
paths={"Sources/LocalClassicsResearchView.swift","Sources/ThreeTopicAnalysisView.swift"}
assert {p["path"] for p in patches}==paths
for path in paths:
    old=subprocess.check_output(["git","show",base+":"+path],cwd=root).decode()
    for p in patches:
        if p["path"]==path:
            assert old.count(p["before"])==1
            old=old.replace(p["before"],p["after"])
    assert (root/path).read_text()==old,path
changed=set(subprocess.check_output(["git","diff","--name-only",base,"HEAD"],cwd=root,text=True).splitlines())
assert changed==paths|{"Sources/ProfessionalClassicsFusion.swift","Sources/ProfessionalClassicsFusionView.swift","docs/gpt-647/ProfessionalClassicsFusionSmoke.swift","docs/gpt-647/classics-fusion-contract.json","docs/gpt-647/verify_classics_fusion_followup.py",".github/workflows/classics-fusion-followup.yml","Sources/ProfessionalReportImageView.swift"},changed
print("PASS exact fusion scope; no engine/model modifications")
