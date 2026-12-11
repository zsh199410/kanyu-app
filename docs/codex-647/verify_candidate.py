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
assert hashlib.sha256((root/contract['path']).read_bytes()).hexdigest() == contract['after_sha256']
assert (root/'design/verify_v6.py').read_bytes()==original('design/verify_v6.py')
assert (root/'project.yml').read_bytes()==original('project.yml')
print('PASS: original 164 contracts preserved, old tests retained, supplemental source bytes, gate and version unchanged')
