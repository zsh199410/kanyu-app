# Additional exact-byte gate; not a native build.
import json, subprocess
from pathlib import Path
root=Path(__file__).resolve().parents[2]
def at(ref,path): return subprocess.check_output(['git','show',ref+':'+path],cwd=root)
def blob(path): return subprocess.check_output(['git','hash-object',path],cwd=root,text=True).strip()
for path,sha in {"docs/codex-647/AI00.md":"70cccfbe76e5aa85aee405291a2a09447dce5b10","docs/codex-647/B03.md":"5627a4e80f5664d1a22714a99eca6790f0349146","docs/codex-647/M00.md":"bdccd3009acbf58f08f2890c4811b4623d2343f4","docs/codex-647/dependencies.json":"011c83bc65bd9fa425dd24a482be6c5dec8f73a4","docs/codex-647/scan_dependencies.py":"0be467fd8878312b89f01efd0afeb311fdb9c917"}.items():
    assert blob(path)==sha, path
assert blob('Sources/LocalAIBackup.swift')=='b569b5ee856d19d375b1591ae18af376dc77ac6e'
prior=json.loads(at('51e8896a4823bae33a38c0b276715f09b064fe98','design/ui-patches-v6.json'))
current=json.loads((root/'design/ui-patches-v6.json').read_text())
assert len(prior)==201 and len(current)==215 and current[:201]==prior
assert (root/'design/verify_v6.py').read_bytes()==at('51e8896a4823bae33a38c0b276715f09b064fe98','design/verify_v6.py')
assert (root/'.github/workflows/build.yml').read_bytes()==at('51e8896a4823bae33a38c0b276715f09b064fe98','.github/workflows/build.yml')
print('PASS: audit evidence, AI backup blob, previous contracts and frozen gates/workflow')
