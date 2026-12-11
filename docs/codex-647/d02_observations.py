"""Synthetic observations of audited merge/filter semantics, not Swift execution.
Run: python3 docs/codex-647/d02_observations.py -v
Fixtures use tracked Person/PeopleExport shapes; no user data.
"""
import copy
import json
from pathlib import Path
import unittest
import uuid
import subprocess
ROOT = Path(__file__).resolve().parents[2]
AUDITED_SHA = 'd41748d6f9042e760fef22a5777309d723bcea72'
def source_at(path):
    return subprocess.check_output(['git', 'show', f'{AUDITED_SHA}:{path}'], cwd=ROOT, text=True)
A = 'AAAAAAAA-0000-4000-8000-000000000001'
B = 'BBBBBBBB-0000-4000-8000-000000000002'
def person(identifier=A, name='合成同名', birth=0):
    return dict(id=identifier, name=name, relation='', gender='M', birthEpoch=birth,
                useLongitude=True, longitude=107.8, tags='synthetic')
def import_loop(existing, incoming):
    # PeopleStore.importData: same UUID (Swift UUID equality), existing wins.
    result = copy.deepcopy(existing)
    for p in incoming:
        if not any(uuid.UUID(q['id']) == uuid.UUID(p['id']) for q in result):
            result.append(copy.deepcopy(p))
    return result
class Observations(unittest.TestCase):
    def test_source_import_loop_is_still_a_skip_on_duplicate(self):
        source = source_at('Sources/PeopleModule.swift')
        self.assertIn('for p in list where !people.contains(where: { $0.id == p.id })', source)
    def test_verified_shapes_array_and_wrapper(self):
        array = json.loads(json.dumps([person()]))
        wrapper = json.loads(json.dumps(dict(schemaVersion=1, people=array)))
        self.assertEqual(wrapper['people'], array)
    def test_same_name_different_uuid_preserved_in_people(self):
        self.assertEqual(len(import_loop([person()], [person(B)])), 2)
    def test_same_uuid_changed_birth_is_skipped(self):
        merged = import_loop([person(birth=0)], [person(birth=86400)])
        self.assertEqual(merged[0]['birthEpoch'], 0)
        self.assertEqual(len(merged), 1)
    def test_case_variant_uuid_does_not_add(self):
        self.assertEqual(len(import_loop([person()], [person(A.lower())])), 1)
    def test_duplicate_import_is_idempotent(self):
        once = import_loop([], [person()])
        self.assertEqual(import_loop(once, [person()]), once)
    def test_duplicate_ids_in_incoming_first_wins(self):
        merged = import_loop([], [person(birth=0), person(birth=86400)])
        self.assertEqual(merged, [person(birth=0)])
    def test_same_name_palm_filter_cannot_disambiguate(self):
        records = [dict(id=B, personName='合成同名', summary='合成观察')]
        first, second = person(), person(B)
        self.assertNotEqual(first['id'], second['id'])
        self.assertEqual([r for r in records if r['personName']==first['name']],
                         [r for r in records if r['personName']==second['name']])
    def test_same_name_palm_production_filter_anchor(self):
        source = source_at('Sources/PalmModule.swift')
        self.assertIn('records.filter { $0.personName == name }', source)
    def test_same_name_forecast_production_filter_anchor(self):
        source = source_at('Sources/PeopleModule.swift')
        self.assertIn('forecastStore.entries.filter { $0.personName == p.name }', source)
    def test_backup_file_list_has_four_data_files(self):
        source = source_at('Sources/BackupModule.swift')
        block = source.split('private var sourceFiles:',1)[1].split('private var icloudAvailable',1)[0]
        self.assertEqual(block.count('docs.appendingPathComponent('), 4)
        self.assertNotIn('KanyuExports', block)
    def test_legacy_marks_preserved_separately(self):
        source = source_at('Sources/BackupModule.swift')
        self.assertIn('verify-marks-v1-unassigned.json', source)
        self.assertIn('mergeMarks(marks, key: VerifyStore.legacyKey)', source)
if __name__ == '__main__':
    unittest.main()
