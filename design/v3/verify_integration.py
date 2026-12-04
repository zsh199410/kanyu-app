#!/usr/bin/env python3
"""Static integrity only. Does not claim runtime, entry traversal or visual approval."""
import hashlib, json, pathlib, subprocess
root = pathlib.Path(__file__).resolve().parents[2]
base = 'acee726a93e9ef6c01f4e9be14aabf27b8ac53c9'
# Owner-authorized navigation-only migration. Exact old/new pins and literal patch replay.
# All other baseline files still require byte-for-byte equality.
migration_pins = {
    "UITests/NavigationSmokeTests.swift": ("994de2ed4d4025d6476b40a7c56c7ca51d69ee36", "f67bf3378a52faae650bfdcfc7ed605ec5d8e30c"),
    "UITests/V5NavigationUITests.swift": ("65b6d72b989bf883074118121ab9c6bd4b6434ba", "9e316edc7465f347a6eabc8ededcbfae31e51910"),
    "UITests/V5VisualAcceptanceTests.swift": ("73db2e447be313d441f115f5430c83ca6a30a815", "6eff006f7f83356f33b9bd717b78a3420c1a3f66"),
    "UITests/V5ArchiveCreationUITests.swift": ("6aca4e99c4f51d5952787fb6fec9512c67a90500", "cf86fe680cd1f2e9feb3c3384a6d5c563f7e7475"),
    "UITests/V5HomeQuickCreateUITests.swift": ("e0cbb2a53541329f4c78a470d5f19a4658eddb57", "b3f572a5b4462485071b6e2ff0a38556ca882437"),
    "UITests/V5PersonLifecycleUITests.swift": ("2bb2c597b4d7678f6279f77ba8a012a155e6ea0c", "4ceb7551ba01147f200882cea4c13e5bacb6a8ef"),
    "UITests/V5PosterSharingUITests.swift": ("ff197bcc4aa3b08a783bf7f6f943cd45345ea653", "4689abd64a433c564478416b3071e735f9ac1694"),
    "UITests/V5PublicationSharingUITests.swift": ("93a9231c15fcfde6e1f8d63d2ca1278273cf728f", "ae7b99b05001e1149d58446c3706337a9df48695"),
    "UITests/PosterExportAcceptanceUITests.swift": ("b2581be6ea39110b1e1233ea181e10022ed6ad9c", "4ebaf8d79500d949e4e776d0418041d74c93b43a"),
}
migration = json.loads((root/'design/v3/navigation-migration-exact-patches.json').read_text())
migration_rows = {r['path']:r for r in migration['records']}
assert set(migration_rows) == set(migration_pins) and len(migration['records']) == 9
for path, (old_blob, new_blob) in migration_pins.items():
    row = migration_rows[path]
    assert (row['oldBlob'], row['newBlob']) == (old_blob, new_blob), path
    assert subprocess.check_output(['git','rev-parse',base+':'+path],cwd=root,text=True).strip() == old_blob, path
    expected = subprocess.check_output(['git','show',base+':'+path],cwd=root).decode()
    for patch in row['changes']:
        assert expected.count(patch['before']) == patch['count'], 'Navigation migration anchor drift: '+path
        expected = expected.replace(patch['before'], patch['after'])
    assert expected.encode() == (root/path).read_bytes(), 'Unreviewed navigation migration: '+path
    assert subprocess.check_output(['git','hash-object',path],cwd=root,text=True).strip() == new_blob, path
# All other pre-existing tests, algorithm golden and all 60 poster assets stay byte-identical.
for folder in ['Tests', 'UITests', 'Resources/V5Artwork', 'design/acceptance']:
    paths = subprocess.check_output(['git', 'ls-tree', '-r', '--name-only', base, '--', folder], cwd=root, text=True).splitlines()
    for path in paths:
        old = subprocess.check_output(['git', 'show', base+':'+path], cwd=root)
        if path in migration_pins:
            # Already verified against the exact authorized old/new patch above.
            continue
        if path == 'Tests/ReadableExperienceTests.swift':
            # D9 changes presentation expectations only; replay one reviewed literal patch.
            patches = [p for p in json.loads((root/'design/ui-patches-v6.json').read_text())
                       if p.get('contract') == 'V3_PDF_D9_TEST_EXPECTATION_V1']
            assert len(patches) == 1 and patches[0]['path'] == path and patches[0]['count'] == 1
            patch = patches[0]
            before, after = patch['before'].encode(), patch['after'].encode()
            assert old.count(before) == 1, 'D9 test expectation anchor drift'
            old = old.replace(before, after)
        assert (root/path).read_bytes() == old, 'Frozen file changed: '+path
for path in ['Sources/BaziModule.swift', 'Sources/ZiweiModule.swift', 'Sources/QimenModule.swift', 'Sources/PeopleModule.swift', 'Sources/PosterFamilyExport.swift', 'Sources/ReportModule.swift']:
    expected = subprocess.check_output(['git', 'show', base+':'+path], cwd=root)
    if path == 'Sources/ReportModule.swift':
        # Preserve the three original PDF isolation patches; authorize only
        # the three exact D9 presentation anchors as an additional contract.
        all_patches = json.loads((root/'design/ui-patches-v6.json').read_text())
        for contract in ['V3_PDF_EXPORT_ISOLATION_V1', 'V3_PDF_D9_PRESENTATION_V1']:
            patches = [p for p in all_patches if p.get('contract') == contract]
            assert len(patches) == 3 and all(p['path'] == path and p['count'] == 1 for p in patches)
            for p in patches:
                before, after = p['before'].encode(), p['after'].encode()
                assert expected.count(before) == 1, 'PDF protected anchor drift: ' + contract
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
