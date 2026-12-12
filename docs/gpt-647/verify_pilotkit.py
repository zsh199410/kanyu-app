import json, subprocess
from pathlib import Path
root=Path(__file__).resolve().parents[2]
def at(commit,path):
    return subprocess.check_output(['git','show',commit+':'+path],cwd=root)
base='65a10210bb2a291dabb9ac8b12bde0c8c75a9565'
manifest=json.loads((root/'docs/gpt-647/module-manifest.json').read_text())
module=manifest['modules'][0]
assert module['path']=='Packages/KanyuPilotKit' and module['dependencies']==[]
for path,sha in {"Package.swift":"95c9218e4471a56c8ac2d0117617d8ce43041cf8","Sources/KanyuPilotKit/DisplayTimeReceipt.swift":"e69ffe37a7abe0b08e2d4af3c8db2052ec9a70fd","Sources/KanyuPilotKit/TrueSolarTime.swift":"c67fdba5eec4696d8214affdeeb142410b824234","Sources/KanyuPilotKit/ToolHelpContentView.swift":"7ab6df58f071e6ea02067702f53720005a3e3a59","Tests/KanyuPilotKitTests/TimeParityTests.swift":"d7b07d03ccdcb8b92064a3fa4fbc5560c9fe78d9"}.items():
    full=module['path']+'/'+path
    assert module['files'][path]==sha
    assert subprocess.check_output(['git','hash-object',full],cwd=root,text=True).strip()==sha, full
for name in ['TrueSolarTime','DisplayTimeReceipt']:
    new=(root/('Packages/KanyuPilotKit/Sources/KanyuPilotKit/'+name+'.swift')).read_bytes()
    assert new.replace(b'public enum ',b'enum ').replace(b'public static func ',b'static func ')==at(base,'Sources/'+name+'.swift'), name
assert (root/'Sources/DisplayTimeReceipt.swift').read_text()=="// M01: compatibility facade; unchanged Beijing display receipt is in KanyuPilotKit.\nimport KanyuPilotKit\n\ntypealias DisplayTimeReceipt = KanyuPilotKit.DisplayTimeReceipt\n"
assert (root/'Sources/TrueSolarTime.swift').read_text()=="// M01: compatibility facade; unchanged calculation is implemented in KanyuPilotKit.\nimport KanyuPilotKit\n\ntypealias TrueSolarTime = KanyuPilotKit.TrueSolarTime\n"
before=json.loads(at(base,'design/ui-patches-v6.json'))
after=json.loads((root/'design/ui-patches-v6.json').read_text())
assert len(before)==182 and after[:182]==before
pilot=json.loads(at('c475d26db5e706dc0182a9b0c5d342355b13b2b8','design/ui-patches-v6.json'))
assert len(pilot)==185 and after[:185]==pilot
nine=json.loads(at('51e8896a4823bae33a38c0b276715f09b064fe98','design/ui-patches-v6.json'))
assert len(nine)==201 and after[:201]==nine
unified=json.loads(at('dd30a8bb76aa2e4759cf3720c283026b8ebd99fa','design/ui-patches-v6.json'))
assert len(unified)==215 and after[:215]==unified
green=json.loads(at('f3e03bf14d4d6fc3304d4cd5f84a2e5a39eb2061','design/ui-patches-v6.json'))
assert len(green)==216 and after[:216]==green and len(after)==260 and after[:259]==json.loads(subprocess.check_output(['git','show','4ae25559fb7a0b43ba6bc8e37b721467e11e34ab:design/ui-patches-v6.json'],cwd=root)) and after[:252]==json.loads(subprocess.check_output(['git','show','28e161882071cdb5d2555d898a46d1bb0734940d:design/ui-patches-v6.json'],cwd=root)) and after[:233]==json.loads(subprocess.check_output(['git','show','1a6c677f10973fa33d5662fd9cee81a7806734df:design/ui-patches-v6.json'],cwd=root)) and after[:226]==json.loads(subprocess.check_output(['git','show','cdaac2537a891e78d7ed5a198abf88fa5102d689:design/ui-patches-v6.json'],cwd=root))
old_gate = at(base,'design/verify_v6.py')
old_gate_anchor = "assert mask_app(home_layout_v6(original('Sources/KanyuApp.swift'))) == mask_app((ROOT/'Sources/KanyuApp.swift').read_text()), 'Engine or other app code changed'".encode("utf-8")
new_gate_anchor = "expected_app = home_layout_v6(original('Sources/KanyuApp.swift'))\nfs_before = \"            Section(\\\"本地结论（分层）\\\".scriptConverted) {\"\nfs_after = \"            Section(\\\"本地 AI · 堪舆盘面\\\") {\\n                AutoModuleAIPanel(title: \\\"堪舆\\\", facts: ModuleAIFacts.fengshui(period: period, sit: sitMountain, face: faceMountain, chart: chart, annualYear: annualYear), rule: \\\"当前案件的原生坐向、元运与飞星 · 手选或实测以定盘收据为准\\\")\\n            }\\n            Section(\\\"本地结论（分层）\\\".scriptConverted) {\"\nassert expected_app.count(fs_before) == 1, 'Fengshui AI UI anchor drift'\nexpected_app = expected_app.replace(fs_before, fs_after)\nassert mask_app(expected_app) == mask_app((ROOT/'Sources/KanyuApp.swift').read_text()), 'Engine or other app code changed'".encode("utf-8")
assert old_gate.count(old_gate_anchor) == 1
assert (root/'design/verify_v6.py').read_bytes() == old_gate.replace(old_gate_anchor, new_gate_anchor)
print('PASS: exact pilotkit blobs, frozen time formulas, facades and prior contracts')
