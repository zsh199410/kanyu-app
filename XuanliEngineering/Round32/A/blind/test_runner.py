import copy
import pathlib
import sys
import unittest

sys.path.insert(0,str(pathlib.Path(__file__).resolve().parent))
import runner as r
# Test-only synthetic inputs and mock judgements; these are not research cases.
def fixture():
    gz=[r.STEMS[i%10]+r.BRANCHES[i%12] for i in range(60)]
    cases=[]
    key={"schema":"G14-key-1","study_id":"G14-BLIND-01","salt":"a"*64,"cases":[]}
    for i in range(60):
        p=[gz[i],gz[(i+1)%60],gz[(i+2)%60],gz[(i+3)%60]]
        cid="B-"+format(i,"016x")
        cases.append({"id":cid,"pillars":p,"day_master":p[2][0],"birth_year":1900,
                     "qiyun_year":1908,"dayun":[[gz[0],1908]],"target_year":1910,"gender":"M"})
        key["cases"].append({"id":cid,"subject_token":format(i,"064x"),
           "type":"positive" if i<40 else "negative",
           "facts":[{"event_class":"财","person":"本人","year":1910}] if i<40 else [],
           "birth_source_refs":["synthetic-test-source-1","synthetic-test-source-2"],
           "outcome_source_refs":["synthetic-test-source-3","synthetic-test-source-4"],"independent_review":True})
    return {"schema":"G14-blind-1","study_id":"G14-BLIND-01","custodian_commitment":r.digest(key),"cases":cases},key
def judgment(ec,person="本人",luoshi="落实"):
    return {"event_class":ec,"person":person,"year":1910,"basis":"synthetic unit test","luoshi":luoshi}
class Tests(unittest.TestCase):
    def test_valid_structure(self):
        d,k=fixture();self.assertEqual(len(r.validate_inputs(d)),60);self.assertEqual(len(r.validate_reveal(d,k)),60)
    def test_no_labels_in_inputs(self):
        d,_=fixture();d["cases"][0]["facts"]=[]
        with self.assertRaises(ValueError):r.validate_inputs(d)
    def test_duplicate_and_known_reject(self):
        d,_=fixture();d["cases"][1]["pillars"]=d["cases"][0]["pillars"]
        with self.assertRaises(ValueError):r.validate_inputs(d)
        d,_=fixture();d["cases"][0]["pillars"]="己卯 丙子 庚寅 辛巳".split()
        with self.assertRaises(ValueError):r.validate_inputs(d)
    def test_population_and_commitment(self):
        d,k=fixture();d["cases"].pop()
        with self.assertRaises(ValueError):r.validate_inputs(d)
        d,k=fixture();k["salt"]="b"*64
        with self.assertRaises(ValueError):r.validate_reveal(d,k)
        d["custodian_commitment"]=r.digest(k)
        self.assertEqual(len(r.validate_reveal(d,k)),60)
        k["cases"][40]["type"]="positive";k["cases"][40]["facts"]=[{"event_class":"财","person":"本人","year":1910}]
        d["custodian_commitment"]=r.digest(k)
        with self.assertRaises(ValueError):r.validate_reveal(d,k)
    def test_duplicate_subject(self):
        d,k=fixture();k["cases"][1]["subject_token"]=k["cases"][0]["subject_token"]
        d["custodian_commitment"]=r.digest(k)
        with self.assertRaises(ValueError):r.validate_reveal(d,k)
    def test_abstain_no_false_credit(self):
        _,k=fixture()
        c=k["cases"][40];j=judgment("证据不足","未定","未判定")
        self.assertEqual(r.score_slot(j,c,set(),False),.5)
        self.assertEqual(r.score_slot(j,c,set(),True),0)
        self.assertEqual(r.score_slot(judgment("守年/平年"),c,set(),True),1)
        self.assertEqual(r.score_slot(judgment("婚","配偶"),c,set(),True),0)
    def test_no_double_match_and_human_cap(self):
        _,k=fixture();c=k["cases"][0];used=set()
        self.assertEqual(r.score_slot(judgment("财"),c,used,True),1)
        self.assertEqual(r.score_slot(judgment("财"),c,used,True),0)
        c["facts"]=[{"event_class":"人身","person":"本人","year":1910}]
        self.assertEqual(r.score_slot(judgment("人身"),c,set(),True),.5)
    def test_legacy_score_exact(self):
        # Compare the full discrete scoring logic with the actual original
        # scorer, not with historical answers or modified thresholds.
        sys.path.insert(0,str(r.A/"legacy/tools/tests"))
        import test_g14_zuogong as old
        for event in r.EVENTS:
            for actual in r.CLASSES:
                for person in ("本人","配偶"):
                    for luoshi in ("落实","半落实","不落实"):
                        for t in ("positive","negative"):
                            c={"type":t,"facts":[{"event_class":actual,"person":"本人","year":1910}]}
                            j=judgment(event,person,luoshi)
                            a=set();b=set()
                            self.assertEqual(r.score_slot(j,c,a,False),old.score_judgment(j,c["facts"],t,b))
                            self.assertEqual(a,b)
    def test_coverage_and_negative_metrics_separate(self):
        d,k=fixture();keys=r.validate_reveal(d,k)
        rows=[{"id":c["id"],"v13":[judgment("财"),judgment("证据不足","未定"),judgment("守年/平年")]} for c in d["cases"]]
        m=r.metrics(rows,keys,"v13",{c["id"]:1910 for c in d["cases"]})
        self.assertEqual(m["n"],180)
        self.assertEqual(m["strict_score"],60)
        self.assertEqual(m["legacy_R8_score"],70)
        self.assertEqual(m["abstentions"],60)
        self.assertEqual(m["coverage"]["J2"],[0,60])
        self.assertEqual(m["actual_concrete_negative_fp"],[20,60])
        self.assertEqual(m["specific_claim_full_hits"],[40,60])
    def test_frozen_source_hashes(self):
        self.assertEqual(len(r.verify_sources()),4)
if __name__=="__main__":unittest.main(verbosity=2)
