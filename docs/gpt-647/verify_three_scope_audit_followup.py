import json, subprocess
from pathlib import Path
root=Path(__file__).resolve().parents[2]
base="f7ccf42b5783b775418a83fb6a66708fafcec7c4"
patches=json.loads((root/"docs/gpt-647/three-scope-audit-contract.json").read_text())
paths={"Sources/ProfessionalReportImageView.swift","Sources/ThreeTopicAnalysisView.swift"}
assert {p["path"] for p in patches}==paths
for path in paths:
    old=subprocess.check_output(["git","show",base+":"+path],cwd=root).decode()
    for p in patches:
        if p["path"]==path:
            assert old.count(p["before"])==1
            old=old.replace(p["before"],p["after"])
    assert (root/path).read_text()==old,path
changed=set(subprocess.check_output(["git","diff","--name-only",base,"HEAD"],cwd=root,text=True).splitlines())
assert changed==paths|{"Sources/ThreeScopeAudit.swift","Sources/ThreeScopeAuditPanel.swift","docs/gpt-647/ThreeScopeAuditSmoke.swift","ProfessionalTests/ThreeScopeNativeAuditTests.swift","docs/gpt-647/three-scope-audit-contract.json","docs/gpt-647/verify_three_scope_audit_followup.py",".github/workflows/narrative-followup.yml"},changed
print("PASS exact PDF API fix and evidence audit scope; original engines unchanged")
