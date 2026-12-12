# Static supplement; run with the existing verify_v6.py and Codex verifier.
import json, subprocess
from pathlib import Path
root=Path(__file__).resolve().parents[2]
base='d9f6f8bf5afe9b60dcabab7531ad98e0d9121489'
prior=json.loads(subprocess.check_output(['git','show',base+':design/ui-patches-v6.json'],cwd=root))
actual=json.loads((root/'design/ui-patches-v6.json').read_text())
assert len(prior)==179 and actual[:179]==prior
ai_contracts=json.loads(subprocess.check_output(['git','show','65a10210bb2a291dabb9ac8b12bde0c8c75a9565:design/ui-patches-v6.json'],cwd=root))
assert len(ai_contracts)==182 and actual[:182]==ai_contracts
pilot_contracts=json.loads(subprocess.check_output(['git','show','c475d26db5e706dc0182a9b0c5d342355b13b2b8:design/ui-patches-v6.json'],cwd=root))
assert len(pilot_contracts)==185 and actual[:185]==pilot_contracts
nine_contracts=json.loads(subprocess.check_output(['git','show','51e8896a4823bae33a38c0b276715f09b064fe98:design/ui-patches-v6.json'],cwd=root))
assert len(nine_contracts)==201 and actual[:201]==nine_contracts
unified=json.loads(subprocess.check_output(['git','show','dd30a8bb76aa2e4759cf3720c283026b8ebd99fa:design/ui-patches-v6.json'],cwd=root))
assert len(unified)==215 and actual[:215]==unified
green=json.loads(subprocess.check_output(['git','show','f3e03bf14d4d6fc3304d4cd5f84a2e5a39eb2061:design/ui-patches-v6.json'],cwd=root))
assert len(green)==216 and actual[:216]==green and len(actual)==260 and actual[:259]==json.loads(subprocess.check_output(['git','show','4ae25559fb7a0b43ba6bc8e37b721467e11e34ab:design/ui-patches-v6.json'],cwd=root)) and actual[:252]==json.loads(subprocess.check_output(['git','show','28e161882071cdb5d2555d898a46d1bb0734940d:design/ui-patches-v6.json'],cwd=root)) and actual[:233]==json.loads(subprocess.check_output(['git','show','1a6c677f10973fa33d5662fd9cee81a7806734df:design/ui-patches-v6.json'],cwd=root)) and actual[:226]==json.loads(subprocess.check_output(['git','show','cdaac2537a891e78d7ed5a198abf88fa5102d689:design/ui-patches-v6.json'],cwd=root))
assert subprocess.check_output(['git','hash-object','Sources/LocalAIContracts.swift'],cwd=root,text=True).strip()=='630929d8a6096cd4120238ffb53a5a41887226e2'
assert not any(s in (root/'Sources/AskModule.swift').read_text() for s in ['URLSession','https://','FreeLLMAPI','enum AskClient'])
print('PASS: prior contracts, tested local core blob, no old Ask HTTP client')
