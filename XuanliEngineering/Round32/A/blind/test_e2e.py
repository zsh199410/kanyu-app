"""Synthetic-only end-to-end CLI smoke and tamper rejection.
No real people, source documents, outcome claims or held-out scores."""
import copy
import json
import pathlib
import subprocess
import sys
import tempfile
import unittest

sys.path.insert(0,str(pathlib.Path(__file__).resolve().parent))
import runner as r
from test_runner import fixture

def cli(*args):
    return subprocess.run([sys.executable,"-I","-B",str(r.HERE/"runner.py"),*map(str,args)],
                          capture_output=True,text=True,timeout=90)

class EndToEnd(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tmp=tempfile.TemporaryDirectory()
        cls.root=pathlib.Path(cls.tmp.name)
        cls.inputs,cls.key=fixture()
        cls.input_path=cls.root/"inputs.json"
        cls.key_path=cls.root/"answer-key.json"
        cls.pred_path=cls.root/"locked-predictions.json"
        r.save(cls.input_path,cls.inputs)
        r.save(cls.key_path,cls.key)
        # Commit-key is a custodian-only command. The developer process
        # receives only the anonymous inputs; the key is physically absent
        # from the prediction directory until the prediction is locked.
        c=cli("commit-key",cls.key_path)
        if c.returncode or c.stdout.strip()!=cls.inputs["custodian_commitment"]:
            raise RuntimeError("synthetic commitment failure: "+c.stderr)
        cls.key_path.unlink()
        p=cli("predict",cls.input_path,cls.pred_path)
        if p.returncode:raise RuntimeError("synthetic predict failure: "+p.stderr)
        cls.pred=r.load(cls.pred_path)
        cls.locked=r.digest(cls.pred)
        if "RECEIPT_SHA256 "+cls.locked not in p.stdout:
            raise RuntimeError("prediction receipt hash mismatch")
        r.save(cls.key_path,cls.key)
        cls.report_path=cls.root/"report.json"
        e=cli("evaluate",cls.input_path,cls.pred_path,cls.key_path,cls.locked,cls.report_path)
        if e.returncode:raise RuntimeError("synthetic reveal failure: "+e.stderr)
        cls.report=r.load(cls.report_path)
    @classmethod
    def tearDownClass(cls):cls.tmp.cleanup()
    def reject(self,stage,inputs=None,pred=None,key=None,locked=None):
        with tempfile.TemporaryDirectory() as tmp:
            d=pathlib.Path(tmp)
            p=d/"input.json";q=d/"pred.json";k=d/"key.json";o=d/"output.json"
            r.save(p,self.inputs if inputs is None else inputs)
            if stage=="predict":
                result=cli("predict",p,o)
            else:
                r.save(q,self.pred if pred is None else pred)
                r.save(k,self.key if key is None else key)
                result=cli("evaluate",p,q,k,self.locked if locked is None else locked,o)
            self.assertNotEqual(result.returncode,0,result.stdout)
            self.assertFalse(o.exists(),"invalid run produced a receipt")
            return result.stderr
    def test_three_real_rule_arms_and_scope(self):
        self.assertEqual(len(self.pred["rows"]),60)
        for row in self.pred["rows"]:
            self.assertEqual(set(row),{"id","v12","v13","control"})
            for arm in ("v12","v13","control"):
                self.assertEqual(len(row[arm]),3)
        for arm in ("v12","v13","control"):
            m=self.report["metrics"][arm]
            self.assertEqual(m["n"],180)
            self.assertEqual(m["actual_concrete_negative_fp"][1],60)
            self.assertEqual(m["coverage"]["all"][1],180)
            self.assertEqual(len(m["per_case_strict"]),60)
        self.assertFalse(self.report["production_approved"])
        self.assertFalse(self.report["custody_independence_verified"])
    def test_reproducible_receipt(self):
        with tempfile.TemporaryDirectory() as tmp:
            out=pathlib.Path(tmp)/"repeat.json"
            result=cli("predict",self.input_path,out)
            self.assertEqual(result.returncode,0,result.stderr)
            self.assertEqual(r.digest(r.load(out)),self.locked)
            self.assertEqual(r.load(out),self.pred)
    def test_changed_prediction_and_rehashed_tamper(self):
        p=copy.deepcopy(self.pred);p["rows"][0]["v13"][0]["basis"]+=" tampered"
        self.assertIn("prediction receipt must match",self.reject("evaluate",pred=p))
        self.assertIn("prediction mismatch",self.reject("evaluate",pred=p,locked=r.digest(p)))
    def test_key_changed_after_commitment(self):
        k=copy.deepcopy(self.key);k["cases"][0]["facts"][0]["event_class"]="婚"
        self.assertIn("revealed key does not match commitment",self.reject("evaluate",key=k))
    def test_changed_input_after_lock(self):
        d=copy.deepcopy(self.inputs);d["cases"][0]["target_year"]+=1
        self.assertIn("prediction/input mismatch",self.reject("evaluate",inputs=d))
    def test_prediction_source_tamper(self):
        p=copy.deepcopy(self.pred);p["source_sha256"]["v13/zuogong_v13.py"]="0"*64
        self.assertIn("prediction source drift",self.reject("evaluate",pred=p,locked=r.digest(p)))
    def test_wrong_lock_hash(self):
        self.assertIn("prediction receipt must match",self.reject("evaluate",locked="0"*64))
    def test_label_leakage_rejected(self):
        d=copy.deepcopy(self.inputs);d["cases"][0]["type"]="positive"
        self.assertIn("input must not contain identity/labels/notes",self.reject("predict",inputs=d))
    def test_existing_prediction_not_overwritten(self):
        before=self.pred_path.read_bytes()
        p=cli("predict",self.input_path,self.pred_path)
        self.assertNotEqual(p.returncode,0)
        self.assertIn("refusing to overwrite",p.stderr)
        self.assertEqual(before,self.pred_path.read_bytes())
if __name__=="__main__":unittest.main(verbosity=2)
