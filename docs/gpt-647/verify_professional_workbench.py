"""Exact independent workbench scope; original calculation code is unchanged."""
from pathlib import Path
import json, subprocess
root=Path(__file__).resolve().parents[2]
base="fd7646a1c1b524f7ca21f956047bf81d27c56eb4"
def old(path):
    return subprocess.check_output(["git","show",base+":"+path],cwd=root)
patches=json.loads((root/"docs/gpt-647/professional-workbench-contract.json").read_text())
assert {p["path"] for p in patches}=={"Sources/LocalAIControlCenter.swift","Sources/HomeTabs.swift"}
for path in {p["path"] for p in patches}:
    expected=old(path).decode()
    for p in patches:
        if p["path"]==path:
            assert expected.count(p["before"])==1,path
            expected=expected.replace(p["before"],p["after"])
    assert (root/path).read_text()==expected,path
changed=set(subprocess.check_output(["git","diff","--name-only",base,"HEAD"],cwd=root,text=True).splitlines())
assert changed=={"Sources/LocalAIControlCenter.swift","Sources/HomeTabs.swift","Sources/ProfessionalWorkbenchView.swift","docs/gpt-647/professional-workbench-contract.json","docs/gpt-647/verify_professional_workbench.py",".github/workflows/professional-workbench-validation.yml"},changed
print("PASS exact independent UI additions, native algorithms unchanged")
