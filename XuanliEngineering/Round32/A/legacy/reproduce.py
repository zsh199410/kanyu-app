#!/usr/bin/env python3
"""Test-only replay of the transferred G14 and C10 originals.
Run from any directory: python3 XuanliEngineering/Round32/A/legacy/reproduce.py
--verify-only checks the frozen inputs and scoring population without running the engine.
No fixture generator is run. Original keys, rules and thresholds are never rewritten.
"""
import hashlib
import json
from pathlib import Path
import subprocess
import sys

ROOT = Path(__file__).resolve().parent
# Exact Git object IDs and byte counts independently read at transfer commit c7f1e8a.
# SHA256 prefixes are the corresponding Muse transfer receipts; emit full hashes.
LOCK = {
    "research/G14-预注册协议-2026-11-09.md": (51866, "7b2c39a1d48e7001693eddb37130471a93ea1c66", "ed4e6ee1"),
    "research/G14-新集人物核查-2026-11-09.md": (11381, "e322bedb5fbd66855aafca3e32f364c534f1d856", "8cd72471"),
    "research/多流派对照-spike-2026-11-09.md": (28522, "089ff49be9cc799682f9b4800e3faec5c5e5338b", "38ad114e"),
    "app/zuogong.py": (34409, "f3b41df92892976f3b9308f54f8b72683a155575", "9911f0cd"),
    "app/zhuanwang.py": (10057, "7dfe83c55bb5c6c2d5d6a1b06f42178dc6b03f2b", "e233c7f3"),
    "tools/tests/g14_preregistered.json": (7695, "49fd582ac8884f440525de880e8e6e91753367d9", "cd6c4030"),
    "tools/tests/g14_preregistered_v12.json": (12400, "d58266d3161725e3fc9626c13a80e18070d0209c", "1d5bc7d1"),
    "tools/tests/test_g14_zuogong.py": (19990, "99ca7437da0fa630f37a4b3b312e86374625304a", "a59d6c08"),
    "tools/tests/test_g14_zuogong_v12.py": (8466, "458d715bfee03c4c7912ea8b9becf6d717604be6", "cd7e2c10"),
    "tools/tests/build_g14_v12.py": (8417, "73ed4c1b8cf08e8005cb917c270b8f7a6bea3a6f", "74b63ae4"),
    "tools/tests/test_c10_zhuanwang.py": (7132, "f8c24ed4f2a6a58a9498f46c1f43b98f1f160dda", "d7cc3bf0"),
}
def require(condition, message):
    if not condition:
        raise SystemExit(message)

for name, (size, blob, prefix) in LOCK.items():
    data = (ROOT / name).read_bytes()
    digest = hashlib.sha256(data).hexdigest()
    got_blob = hashlib.sha1(b"blob " + str(len(data)).encode() + b"\0" + data).hexdigest()
    require(len(data) == size and got_blob == blob and digest.startswith(prefix),
            "FROZEN INPUT MISMATCH: " + name)
    print("LOCK", name, len(data), got_blob, digest, flush=True)

tests = ROOT / "tools/tests"
old = json.loads((tests / "g14_preregistered.json").read_text(encoding="utf-8"))["cases"]
new = json.loads((tests / "g14_preregistered_v12.json").read_text(encoding="utf-8"))["cases"]
require([c["id"] for c in old] == ["G14-%02d" % i for i in range(1, 13)], "old case IDs")
require([c["id"] for c in new] == ["V2-%02d" % i for i in range(1, 13)], "new case IDs")
pending = [c["id"] for c in old if c["type"] == "pending"]
scored = [c["id"] for c in old if c["type"] != "pending" and c["id"] != "G14-03"]
require(pending == ["G14-12"] and len(scored) == 10 and not old[-1]["facts"], "old scoring population")
require(all(c["type"] in ("positive", "negative") for c in new), "new scoring population")
require(sum(c["type"] == "negative" for c in old) == 3 and
        sum(c["type"] == "negative" for c in new) == 3, "negative quota")
print("POPULATION", json.dumps({"old_cases":12,"old_scored":10,"old_items":30,
      "old_pending":pending,"old_downgraded":["G14-03"],"new_cases":12,"new_items":36,
      "new_negative":3,"forward_due":"2026-12-31","runtime_replay":False}), flush=True)
if "--verify-only" in sys.argv:
    sys.exit(0)

# The two engines require this exact original dependency. Never substitute a shim.
dep = ROOT / "app/bazi_rules.py"
require(dep.is_file(), "BLOCKED: original legacy/app/bazi_rules.py is absent; no runtime scores")
print("DEPENDENCY_SHA256", hashlib.sha256(dep.read_bytes()).hexdigest(), flush=True)

# -I ignores ambient PYTHONPATH; -B avoids modifying the original tree with pycache.
for name, checks in (("test_g14_zuogong.py", 221), ("test_g14_zuogong_v12.py", 163),
                     ("test_c10_zhuanwang.py", None)):
    p = subprocess.run([sys.executable, "-I", "-B", str(tests / name)],
                       cwd=ROOT, text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    print("HARNESS", name, "exit", p.returncode, flush=True)
    print(p.stdout, flush=True)
    require(p.returncode == 0 and "FAIL:" not in p.stdout, "HARNESS FAILURE: " + name)
    if checks is not None:
        require("PASS: %d checks" % checks in p.stdout, "CHECK COUNT MISMATCH: " + name)

# Call the original harness functions for structured per-case evidence and actual
# conflict branches. No alternative scoring or generated goldens.
sys.dont_write_bytecode = True
sys.path.insert(0, str(tests))
sys.path.insert(0, str(ROOT / "app"))
import test_g14_zuogong as old_harness
import test_g14_zuogong_v12 as new_harness
import zuogong

old_result = old_harness.score_all()
new_result = new_harness.score_v12()
diff = []
def compare(label, expected, actual):
    if expected != actual:
        diff.append({"field":label,"expected":expected,"actual":actual})
def report(name, result, expected_totals, expected_b, expected_c, expected_n):
    cond = old_harness.check_threshold(result)
    summary = {"zuogong":result["zuogong"]["total"],"control":result["control"]["total"],
               "specificity":list(cond["b_detail"]),"negative_false_positives":list(cond["c_detail"]),
               "n":list(cond["e_n"]),"passed":cond["passed"],
               "per_case":{cid:[row["zuogong"]["total"],row["control"]["total"]]
                           for cid,row in result["per_case"].items()}}
    print("RESULT", name, json.dumps(summary,ensure_ascii=False), flush=True)
    compare(name+".totals",expected_totals,[summary["zuogong"],summary["control"]])
    compare(name+".specificity",expected_b,summary["specificity"])
    compare(name+".negative",expected_c,summary["negative_false_positives"])
    compare(name+".n",expected_n,summary["n"])
    compare(name+".threshold",False,summary["passed"])
    return summary
a=report("v1.0_key_v1.2_rules",old_result,[6.5,1.5],[2,14],[5,9],[10,30])
b=report("v1.2_new_key",new_result,[5.0,4.5],[1,19],[5,9],[12,36])
compare("old.G14-12",[None,None],a["per_case"]["G14-12"])
for i,value in enumerate([.5,.5,.5,0,1,0,1,.5,1,1.5,.5,None],1):
    compare("old.G14-%02d.zuogong"%i,value,a["per_case"]["G14-%02d"%i][0])
for i,pair in enumerate([[0,0],[0,0],[0,0],[0,1],[.5,0],[0,0],[0,0],
                         [1,1],[1,0],[1.5,.5],[1,2],[0,0]],1):
    compare("new.V2-%02d"%i,pair,b["per_case"]["V2-%02d"%i])
for case, control in zip(old[:2],["官印相生","食伤生财"]):
    chart=old_harness.case_to_chart(case)
    result=zuogong.run_case(chart,case["target_year"])
    actual=[result["main_chain"]["kind"],zuogong._item07_branch(chart)]
    print("CONFLICT",case["id"],json.dumps(actual,ensure_ascii=False),flush=True)
    compare(case["id"]+".conflict",["食伤制杀",control],actual)
print("DIFFERENCES",json.dumps(diff,ensure_ascii=False),flush=True)
require(not diff,"REPLAY DIFFERENCES: original scores or branches differ; do not update goldens")
print("REPLAY COMPLETE: matching historical output does not mean threshold passed or predictive validity.")
