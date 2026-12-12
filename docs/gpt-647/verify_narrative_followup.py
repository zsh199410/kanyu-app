import json, subprocess
from pathlib import Path
root=Path(__file__).resolve().parents[2]
base="dc043cb3ffc29fcc365a6d69cb3a0d3d6982cff1"
patches=json.loads((root/"docs/gpt-647/narrative-followup-contract.json").read_text())
paths={"Packages/KanyuQwenKit/Sources/KanyuQwenKit/QwenEngine.swift","Sources/ProfessionalClassicsFusionView.swift","Sources/ThreeTopicAnalysisView.swift"}
assert {p["path"] for p in patches}==paths
for path in paths:
    old=subprocess.check_output(["git","show",base+":"+path],cwd=root).decode()
    for p in patches:
        if p["path"]==path:
            assert old.count(p["before"])==1
            old=old.replace(p["before"],p["after"])
    assert (root/path).read_text()==old,path
changed=set(subprocess.check_output(["git","diff","--name-only",base,"HEAD"],cwd=root,text=True).splitlines())
assert changed==paths|{"Sources/ProfessionalNarrativeContract.swift","Sources/ProfessionalNarrativeView.swift","docs/gpt-647/ProfessionalNarrativeSmoke.swift","docs/gpt-647/narrative-followup-contract.json","docs/gpt-647/verify_narrative_followup.py",".github/workflows/narrative-followup.yml"},changed
print("PASS exact narrative trial scope; previous selection path retained")
