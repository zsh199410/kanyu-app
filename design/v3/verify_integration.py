#!/usr/bin/env python3
"""Static integrity only. Does not claim runtime, entry traversal or visual approval."""
import hashlib, json, pathlib, subprocess
root = pathlib.Path(__file__).resolve().parents[2]
base = 'acee726a93e9ef6c01f4e9be14aabf27b8ac53c9'
# Every pre-existing test, algorithm golden and all 60 poster assets stay byte-identical.
for folder in ['Tests', 'UITests', 'Resources/V5Artwork', 'design/acceptance']:
    paths = subprocess.check_output(['git', 'ls-tree', '-r', '--name-only', base, '--', folder], cwd=root, text=True).splitlines()
    for path in paths:
        old = subprocess.check_output(['git', 'show', base+':'+path], cwd=root)
        assert (root/path).read_bytes() == old, 'Frozen file changed: '+path
for path in ['Sources/BaziModule.swift', 'Sources/ZiweiModule.swift', 'Sources/QimenModule.swift', 'Sources/PeopleModule.swift', 'Sources/PosterFamilyExport.swift', 'Sources/ReportModule.swift']:
    expected = subprocess.check_output(['git', 'show', base+':'+path], cwd=root)
    if path == 'Sources/ReportModule.swift':
        # The only permitted change to this frozen source is the three exact
        # filename-preserving, per-invocation temporary-directory patches.
        patches = [p for p in json.loads((root/'design/ui-patches-v6.json').read_text())
                   if p.get('contract') == 'V3_PDF_EXPORT_ISOLATION_V1']
        if patches:
            assert len(patches) == 3 and all(p['path'] == path and p['count'] == 1 for p in patches)
            for p in patches:
                before, after = p['before'].encode(), p['after'].encode()
                assert expected.count(before) == 1, 'PDF isolation anchor drift'
                expected = expected.replace(before, after)
    assert (root/path).read_bytes() == expected, 'Protected engine/data/export changed: '+path
routes = json.loads((root/'Resources/V3Routes.json').read_text())
assert len(routes) == len({r['id'] for r in routes}) == len({r['accessibilityID'] for r in routes}) == 186
assert [r['target'] for r in routes[:5]] == ['home','bazi','ziwei','qimen','fengshui']
assert all(r['accessibilityID']=='locked.'+r['id'] for r in routes)
for asset in json.loads((root/'design/v3/repaired-art.json').read_text()):
    assert hashlib.sha256((root/asset['path']).read_bytes()).hexdigest() == asset['sha256']
for path, blob in json.loads((root/'design/v3/new-file-blobs.json').read_text()).items():
    assert subprocess.check_output(['git','hash-object',path],cwd=root,text=True).strip() == blob, path
print('PASS: frozen 709 source/tests/poster art; 186 stable route registrations; pinned V3 resources. Runtime/visual/186-click acceptance NOT TESTED.')
