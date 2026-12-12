"""Check exact scope, confirmed compile fix and original rule engine identity."""
import json, subprocess
from pathlib import Path
root=Path(__file__).resolve().parents[2]
base="15aa79d02c84e92a8528c0b6a1588b81de1cd618"
fix="4daba46916553dd7d3ea9a2d63aa951b4b2f1427"
def old(path, ref=base):
    return subprocess.check_output(["git","show",ref+":"+path],cwd=root)
p=json.loads((root/"docs/gpt-647/professional-rule-integration.json").read_text())
assert p["path"]=="Sources/ProfessionalWorkbenchView.swift"
prior=old(p["path"]).decode("utf-8")
assert prior.count(p["before"])==1
assert (root/p["path"]).read_text()==prior.replace(p["before"],p["after"])
for path in ["Sources/LocalClassicsResearchView.swift","docs/gpt-647/classics-compiler-fix.json","docs/gpt-647/verify_classics_compiler_fix.py"]:
    assert (root/path).read_bytes()==old(path,fix),path
for path in ["Sources/InterpretModule.swift","Sources/BaziModule.swift","Sources/ZiweiModule.swift","Sources/QimenModule.swift","Sources/KanyuApp.swift","project.yml",".github/workflows/build.yml","design/ui-patches-v6.json"]:
    assert (root/path).read_bytes()==old(path),path
changed=set(subprocess.check_output(["git","diff","--name-only",base,"HEAD"],cwd=root,text=True).splitlines())
assert changed=={"Sources/LocalClassicsResearchView.swift","docs/gpt-647/classics-compiler-fix.json","docs/gpt-647/verify_classics_compiler_fix.py","Sources/ProfessionalWorkbenchView.swift","Sources/ProfessionalBaziRuleEvidence.swift","docs/gpt-647/professional-rule-integration.json","docs/gpt-647/verify_professional_rule_integration.py",".github/workflows/professional-workbench-validation.yml"},changed
print("PASS original engines unchanged and exact rule/compile-fix integration")
