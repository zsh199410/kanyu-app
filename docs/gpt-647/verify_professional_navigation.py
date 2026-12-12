import json, subprocess
from pathlib import Path
root=Path(__file__).resolve().parents[2]
base="a25f2e4520cbd2e8b005a43d38ef74dcb163cd1b"
patches=json.loads((root/"docs/gpt-647/professional-navigation-contract.json").read_text())
paths={"Sources/ProfessionalWorkbenchView.swift","Sources/V6ReadingViews.swift","Sources/LocalAIControlCenter.swift","Sources/ProfessionalDeepAnalysisView.swift"}
assert {p["path"] for p in patches}==paths
for path in paths:
    old=subprocess.check_output(["git","show",base+":"+path],cwd=root).decode()
    for p in patches:
        if p["path"]==path:
            assert old.count(p["before"])==1
            old=old.replace(p["before"],p["after"])
    assert (root/path).read_text()==old,path
changed=set(subprocess.check_output(["git","diff","--name-only",base,"HEAD"],cwd=root,text=True).splitlines())
assert changed==paths|{"Sources/ProfessionalNavigationCard.swift","UITests/ProfessionalNavigationTests.swift","docs/gpt-647/professional-navigation-contract.json","docs/gpt-647/verify_professional_navigation.py",".github/workflows/narrative-followup.yml","Sources/ThreeTopicAnalysis.swift","Sources/ThreeScopeAudit.swift"},changed
print("PASS exact professional navigation and display-only changes; original engines unchanged")
