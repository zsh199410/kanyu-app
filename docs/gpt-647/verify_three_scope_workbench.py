"""Static integration evidence; actual native compilation, PDF rendering and device tests are separate."""
from pathlib import Path
import subprocess, json
root=Path(__file__).resolve().parents[2]
base="55fed318dd0eade21d4ad8ab8718319a2488dae7"
def old(path):
    return subprocess.check_output(["git","show",base+":"+path],cwd=root)
p=root/"docs/gpt-647/ai-reuse-contract.json"
prior=json.loads(old("docs/gpt-647/ai-reuse-contract.json"))
current=json.loads(p.read_text())
assert current[:len(prior)]==prior and len(current)==len(prior)+11
for path in ["Sources/LocalAIContracts.swift","Sources/AskModule.swift",".github/workflows/build.yml"]:
    assert (root/path).read_bytes()==old(path),path
work=(root/"Sources/ThreeScopeWorkbench.swift").read_text()
for token in ["LocalFactScope.bazi","(.ziwei,","(.qimen,","input.eventTime = event","input.qimenCorrectTime = false","snap.ownerID == person.id","snapshot.person == person","snapshot.event == eventTime","snapshot.rules == LocalFactRules.current","group.id +","reportEvidence: current.report"]:
    assert token in work,token
for token in ["URLSession","ForecastStore","UserDefaults","\.install("]:
    assert token not in work,token
report=(root/"Sources/LocalEvidenceReportView.swift").read_text()
for token in ["CTFrameGetVisibleStringRange","offset == text.length","completeFileProtection","ShareLink(item: pdf)","Button(\"生成 PDF\")"]:
    assert token in report,token
control=(root/"Sources/LocalAIControlCenter.swift").read_text()
for token in ["QwenModelPanel","controller.enabled","kanyu.localai.autoTopic","clearCache()"]:
    assert token in control,token
print("PASS: three-source separation, explicit report export and AI control integration; static only")

# Only the appended archive navigation patch may extend the previous UI contracts.
archive_prior=json.loads(subprocess.check_output(["git","show","4ae25559fb7a0b43ba6bc8e37b721467e11e34ab:design/ui-patches-v6.json"],cwd=root))
archive_current=json.loads((root/"design/ui-patches-v6.json").read_text())
assert len(archive_prior)==259 and archive_current[:259]==archive_prior and len(archive_current)==260
