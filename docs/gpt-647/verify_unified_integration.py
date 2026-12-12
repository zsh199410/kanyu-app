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
assert len(prior)==201 and current[:201]==prior
unified=json.loads(at('dd30a8bb76aa2e4759cf3720c283026b8ebd99fa','design/ui-patches-v6.json'))
assert len(unified)==215 and current[:215]==unified
green=json.loads(at('f3e03bf14d4d6fc3304d4cd5f84a2e5a39eb2061','design/ui-patches-v6.json'))
assert len(green)==216 and current[:216]==green and len(current)==260 and current[:259]==json.loads(subprocess.check_output(['git','show','4ae25559fb7a0b43ba6bc8e37b721467e11e34ab:design/ui-patches-v6.json'],cwd=root)) and current[:252]==json.loads(subprocess.check_output(['git','show','28e161882071cdb5d2555d898a46d1bb0734940d:design/ui-patches-v6.json'],cwd=root)) and current[:233]==json.loads(subprocess.check_output(['git','show','1a6c677f10973fa33d5662fd9cee81a7806734df:design/ui-patches-v6.json'],cwd=root)) and current[:226]==json.loads(subprocess.check_output(['git','show','cdaac2537a891e78d7ed5a198abf88fa5102d689:design/ui-patches-v6.json'],cwd=root))
old_router=at('dd30a8bb76aa2e4759cf3720c283026b8ebd99fa','Sources/AllToolsView.swift')
anchor="@ViewBuilder\nfunc toolDestination(for item: ToolItem, person: Person, chart: BaziChart) -> some View {".encode()
assert old_router.count(anchor)==1
assert (root/'Sources/AllToolsView.swift').read_bytes()==old_router.replace(anchor,b'@MainActor\n'+anchor)
old_gate = at('51e8896a4823bae33a38c0b276715f09b064fe98','design/verify_v6.py')
old_gate_anchor = "assert mask_app(home_layout_v6(original('Sources/KanyuApp.swift'))) == mask_app((ROOT/'Sources/KanyuApp.swift').read_text()), 'Engine or other app code changed'".encode("utf-8")
new_gate_anchor = "expected_app = home_layout_v6(original('Sources/KanyuApp.swift'))\nfs_before = \"            Section(\\\"本地结论（分层）\\\".scriptConverted) {\"\nfs_after = \"            Section(\\\"本地 AI · 堪舆盘面\\\") {\\n                AutoModuleAIPanel(title: \\\"堪舆\\\", facts: ModuleAIFacts.fengshui(period: period, sit: sitMountain, face: faceMountain, chart: chart, annualYear: annualYear), rule: \\\"当前案件的原生坐向、元运与飞星 · 手选或实测以定盘收据为准\\\")\\n            }\\n            Section(\\\"本地结论（分层）\\\".scriptConverted) {\"\nassert expected_app.count(fs_before) == 1, 'Fengshui AI UI anchor drift'\nexpected_app = expected_app.replace(fs_before, fs_after)\nassert mask_app(expected_app) == mask_app((ROOT/'Sources/KanyuApp.swift').read_text()), 'Engine or other app code changed'".encode("utf-8")
assert old_gate.count(old_gate_anchor) == 1
assert (root/'design/verify_v6.py').read_bytes() == old_gate.replace(old_gate_anchor, new_gate_anchor)
assert (root/'.github/workflows/build.yml').read_bytes()==at('51e8896a4823bae33a38c0b276715f09b064fe98','.github/workflows/build.yml')
print('PASS: audit evidence, AI backup blob, previous contracts and frozen gates/workflow')
