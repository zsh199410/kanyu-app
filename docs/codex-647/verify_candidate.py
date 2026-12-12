"""Supplement original gates; this is static evidence, never native test results."""
import hashlib
import json
from pathlib import Path
import subprocess
root = Path(__file__).resolve().parents[2]
def original(path):
    return subprocess.check_output(['git','show','d41748d6f9042e760fef22a5777309d723bcea72:'+path],cwd=root)
contracts=json.loads((root/'design/ui-patches-v6.json').read_text())
assert contracts[:164] == json.loads(original('design/ui-patches-v6.json'))
for name in ['Tests/BackupIntegrityTests.swift','Tests/VerificationIsolationTests.swift']:
    assert (root/name).read_bytes().startswith(original(name)), name
contract=json.loads((root/'docs/codex-647/supplemental-source-contract.json').read_text())
assert hashlib.sha256(original(contract['path'])).hexdigest() == contract['before_sha256']
# Preserve the independently reviewed archive bytes, then admit only the exact AI payload entry.
previous_archive = subprocess.check_output(['git','show','51e8896a4823bae33a38c0b276715f09b064fe98:'+contract['path']],cwd=root)
assert hashlib.sha256(previous_archive).hexdigest() == contract['after_sha256']
old = b'"verify-marks.json", "recent-tools-v2.json"]'
new = b'"verify-marks.json", "recent-tools-v2.json", LocalAIBackup.filename]'
assert previous_archive.count(old) == 1
assert (root/contract['path']).read_bytes() == previous_archive.replace(old,new)
old_gate = original('design/verify_v6.py')
old_gate_anchor = "assert mask_app(home_layout_v6(original('Sources/KanyuApp.swift'))) == mask_app((ROOT/'Sources/KanyuApp.swift').read_text()), 'Engine or other app code changed'".encode("utf-8")
new_gate_anchor = "expected_app = home_layout_v6(original('Sources/KanyuApp.swift'))\nfs_before = \"            Section(\\\"本地结论（分层）\\\".scriptConverted) {\"\nfs_after = \"            Section(\\\"本地 AI · 堪舆盘面\\\") {\\n                AutoModuleAIPanel(title: \\\"堪舆\\\", facts: ModuleAIFacts.fengshui(period: period, sit: sitMountain, face: faceMountain, chart: chart, annualYear: annualYear), rule: \\\"当前案件的原生坐向、元运与飞星 · 手选或实测以定盘收据为准\\\")\\n            }\\n            Section(\\\"本地结论（分层）\\\".scriptConverted) {\"\nassert expected_app.count(fs_before) == 1, 'Fengshui AI UI anchor drift'\nexpected_app = expected_app.replace(fs_before, fs_after)\nassert mask_app(expected_app) == mask_app((ROOT/'Sources/KanyuApp.swift').read_text()), 'Engine or other app code changed'".encode("utf-8")
assert old_gate.count(old_gate_anchor) == 1
assert (root/'design/verify_v6.py').read_bytes() == old_gate.replace(old_gate_anchor, new_gate_anchor)
# M01 authorized two exact local-package registration additions; all prior settings stay exact.
expected_project = original('project.yml')
for before, after in [
    (b'packages:\n  ZIPFoundation:', b'packages:\n  KanyuPilotKit:\n    path: Packages/KanyuPilotKit\n  ZIPFoundation:'),
    (b'    dependencies:\n      - package: ZIPFoundation', b'    dependencies:\n      - package: KanyuPilotKit\n      - package: ZIPFoundation')
]:
    assert expected_project.count(before) == 1
    expected_project = expected_project.replace(before, after)
# AI03: admit only the exact local Qwen package registration.
for before, after in [
    (b'  KanyuPilotKit:\n    path: Packages/KanyuPilotKit\n', b'  KanyuPilotKit:\n    path: Packages/KanyuPilotKit\n  KanyuQwenKit:\n    path: Packages/KanyuQwenKit\n'),
    (b'      - package: KanyuPilotKit\n      - package: ZIPFoundation', b'      - package: KanyuPilotKit\n      - package: KanyuQwenKit\n      - package: ZIPFoundation')
]:
    assert expected_project.count(before)==1
    expected_project=expected_project.replace(before,after)
assert (root/'project.yml').read_bytes() == expected_project
print('PASS: original 164 contracts preserved, old tests retained, supplemental source bytes, gate and version unchanged')
