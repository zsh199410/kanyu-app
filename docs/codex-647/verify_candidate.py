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
assert (root/'design/verify_v6.py').read_bytes()==original('design/verify_v6.py')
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
