"""Synthetic-only tests of private custody packaging."""
import copy
import pathlib
import sys
import tempfile
import unittest

sys.path.insert(0,str(pathlib.Path(__file__).resolve().parent))
import runner as r
import custodian_pack as p
from test_runner import fixture

def collection():
    d,k=fixture()
    rows=[]
    for i,(c,a) in enumerate(zip(d["cases"],k["cases"])):
        rows.append({**{x:c[x] for x in p.INPUT_FIELDS},"subject":"SYNTHETIC-ONLY-"+str(i),
          "type":a["type"],"facts":a["facts"],"birth_source_refs":a["birth_source_refs"],
          "outcome_source_refs":a["outcome_source_refs"],
          "review":{x:(True if x!="negative_year_coverage_verified" or a["type"]=="negative" else None)
                     for x in p.REVIEW_FIELDS}})
    return {"schema":"G14-custodian-collection-1","study_id":"G14-BLIND-01",
            "sampling_policy_ref":"synthetic test only","review_log_ref":"synthetic test only","cases":rows}
class CustodianTests(unittest.TestCase):
    def test_randomized_packages_and_commitments(self):
        d=collection();a,k,m,i=p.package(d);b,l,n,j=p.package(d)
        self.assertNotEqual(k["salt"],l["salt"])
        self.assertTrue(set(x["id"] for x in a["cases"]).isdisjoint(x["id"] for x in b["cases"]))
        self.assertEqual(r.digest(a),m["input_sha256"])
        self.assertEqual(r.digest(k),m["key_commitment"])
        self.assertEqual(len(r.validate_reveal(a,k)),60)
        self.assertFalse(m["independence_verified_by_software"])
    def test_public_bundle_contains_no_labels_or_sources(self):
        d=collection()
        with tempfile.TemporaryDirectory() as tmp:
            dest=pathlib.Path(tmp)/"pack"
            m=p.write_package(d,dest)
            public=dest/"SHARE_ONLY_THIS";private=dest/"PRIVATE_DO_NOT_SHARE"
            self.assertEqual({f.name for f in public.iterdir()},{"inputs.json","manifest.json"})
            self.assertEqual({f.name for f in private.iterdir()},{"answer-key.json","identity-index.json"})
            public_bytes=b"".join(f.read_bytes() for f in public.iterdir())
            for marker in ("SYNTHETIC-ONLY","synthetic-test-source","\"facts\"","\"salt\"","\"subject_token\"","\"type\""):
                self.assertNotIn(marker.encode(),public_bytes)
            self.assertEqual(r.digest(r.load(private/"answer-key.json")),m["key_commitment"])
            with self.assertRaises(ValueError):p.write_package(d,dest)
    def test_incomplete_collection_rejected_before_writing(self):
        d=collection();d["cases"].pop()
        with tempfile.TemporaryDirectory() as tmp:
            dest=pathlib.Path(tmp)/"pack"
            with self.assertRaises(ValueError):p.write_package(d,dest)
            self.assertFalse(dest.exists())
    def test_known_and_normalized_duplicate_subjects(self):
        d=collection();d["cases"][0]["subject"]=next(iter(p.known_subjects()))
        with self.assertRaisesRegex(ValueError,"known/duplicate"):p.package(d)
        d=collection();d["cases"][1]["subject"]=" synthetic-ONLY-0 "
        with self.assertRaisesRegex(ValueError,"known/duplicate"):p.package(d)
    def test_review_and_negative_coverage_required(self):
        d=collection();d["cases"][0]["review"]["birth_time_verified"]=False
        with self.assertRaisesRegex(ValueError,"review incomplete"):p.package(d)
        d=collection();d["cases"][40]["review"]["negative_year_coverage_verified"]=False
        with self.assertRaisesRegex(ValueError,"negative year coverage"):p.package(d)
    def test_checkout_destination_rejected(self):
        with self.assertRaisesRegex(ValueError,"outside the Git checkout"):
            p.write_package(collection(),p.REPO/"must-not-create-private-data")
if __name__=="__main__":unittest.main(verbosity=2)
