#!/usr/bin/env python3
"""Run frozen R8/R9 unchanged, then report explicit abstention sensitivity.
Both existing datasets are now development/replay sets, not independent tests."""
import copy
import hashlib
import json
import pathlib
import subprocess
import sys

HERE = pathlib.Path(__file__).resolve().parent
LEGACY = HERE.parent / "legacy"
sys.dont_write_bytecode = True
sys.path[:0] = [str(LEGACY / "app"), str(LEGACY / "tools/tests"), str(HERE)]
import zuogong as frozen
import zuogong_v13 as candidate
import test_g14_zuogong as old
import test_g14_zuogong_v12 as new

assert frozen.RULES_VERSION == "1.2" and candidate.RULES_VERSION == "1.3"
dep = LEGACY / "app/bazi_rules.py"
assert hashlib.sha256(dep.read_bytes()).hexdigest() == "107b5b0a65f73358520280402a1be6afedb98303c4f2a1a95416ff9451449145"
subprocess.run([sys.executable,"-I","-B",str(LEGACY/"reproduce.py"),"--verify-only"],check=True)
datasets = [("old",old,old.score_all,old.load_preregistered()["cases"],[6.5,1.5],[2,14],[5,9],30),
            ("new_v12",new,new.score_v12,new.load_v12()["cases"],[5.0,4.5],[1,19],[5,9],36)]
out = {"rules_version":"1.3","historical_rules_version":"1.2","independent_holdout":False,
       "production_approved":False,"confidence":"low",
       "limitations":["known outcome sets; small samples; uncertain historical birth times",
                      "R8 legacy generic negative fallback awards 0.5 to unknown labels; strict sensitivity gives abstention zero",
                      "traditional rule comparisons are not evidence of real-world predictive validity"],
       "datasets":{}}
def summarize(r):
    c=old.check_threshold(r)
    return {"zuogong":r["zuogong"]["total"],"control":r["control"]["total"],
            "specificity":list(c["b_detail"]),"negative_false_positives":list(c["c_detail"]),
            "n":r["zuogong"]["n"],"passed":c["passed"],"conditions":c,
            "per_case":{k:[v["zuogong"]["total"],v["control"]["total"]] for k,v in r["per_case"].items()}}
def strict_sensitivity(r):
    # Not R8/R9 replacement. For novel abstentions report zero credit in
    # either cohort, and distinguish uncertainty from actual false positives.
    x=copy.deepcopy(r)
    offset=0
    for cid in x["scored_ids"]:
        for i in range(3):
            if x["zuogong_judgments"][offset+i]["event_class"]==candidate.ABSTAIN:
                x["zuogong_scores"][offset+i]=0.0
                x["per_case"][cid]["zuogong"]["scores"][i]=0.0
        x["per_case"][cid]["zuogong"]["total"]=sum(x["per_case"][cid]["zuogong"]["scores"])
        offset+=3
    assert offset==len(x["zuogong_scores"])
    x["zuogong"]["total"]=sum(x["zuogong_scores"])
    x["zuogong"]["rate"]=x["zuogong"]["total"]/offset
    return summarize(x)
for label,module,score,cases,expected,b,c,n in datasets:
    historical=score()
    hs=summarize(historical)
    assert [hs["zuogong"],hs["control"]]==expected and hs["specificity"]==b and hs["negative_false_positives"]==c and hs["passed"] is False and hs["n"]==n
    try:
        module.zuogong=candidate
        updated=score()
    finally:
        module.zuogong=frozen
    assert updated["control_scores"]==historical["control_scores"]
    assert updated["control_judgments"]==historical["control_judgments"]
    assert updated["scored_ids"]==historical["scored_ids"]
    assert len(updated["zuogong_scores"])==n
    assert all(len(row["zuogong"]["scores"])==3 for row in updated["per_case"].values() if row["zuogong"]["scores"] is not None)
    if label=="old":
        assert updated["per_case"]["G14-12"]["zuogong"]["total"] is None
        assert updated["per_case"]["G14-12"]["control"]["total"] is None
        assert "G14-03" not in updated["scored_ids"] and "G14-12" not in updated["scored_ids"]
    detail={}
    for case in cases:
        chart=old.case_to_chart(case)
        year=case["target_year"]
        before=frozen.run_case(chart,year)
        after=candidate.run_case(chart,year)
        assert after==candidate.run_case(chart,year),"non-deterministic output"
        assert {k:v for k,v in before.items() if k!="zuogong"}=={k:v for k,v in after.items() if k!="zuogong"}
        assert len(after["zuogong"])==3
        assert all(j["year"]==year and j["basis"] for j in after["zuogong"])
        for j in after["zuogong"]:
            if j.get("abstained"):
                assert j["event_class"]==candidate.ABSTAIN and j["person"]=="未定"
        detail[case["id"]]={"before":before["zuogong"],"after":after["zuogong"],
                           "scores":updated["per_case"][case["id"]]["zuogong"]["scores"],
                           "type":case["type"]}
    s=summarize(updated)
    neg=set(updated["negative_ids"])
    scored=set(updated["scored_ids"])
    abstentions=sum(j["event_class"]==candidate.ABSTAIN for j in updated["zuogong_judgments"])
    neg_abstentions=sum(j["event_class"]==candidate.ABSTAIN for cid in neg for j in detail[cid]["after"])
    out["datasets"][label]={"historical_reproduced":hs,"v13_frozen_R8_R9":s,
         "strict_abstention_zero_sensitivity":strict_sensitivity(updated),
         "abstentions":abstentions,"negative_abstentions":neg_abstentions,
         "coverage":(n-abstentions)/n,"details":detail}
    print("V13_RESULT",label,json.dumps({k:v for k,v in out["datasets"][label].items() if k!="details"},ensure_ascii=False),flush=True)
# Preserve actual documented historical conflict branches, not a new claimed win.
for case, expected in zip(old.load_preregistered()["cases"][:2],["官印相生","食伤生财"]):
    chart=old.case_to_chart(case)
    result=candidate.run_case(chart,case["target_year"])
    assert [result["main_chain"]["kind"],frozen._item07_branch(chart)]==["食伤制杀",expected]
out["historical_conflicts_preserved"]=2
out["prospective_G14_12"]={"due":"2026-12-31","counted":False,"original_registration_changed":False}
target=pathlib.Path(sys.argv[1])
target.parent.mkdir(parents=True,exist_ok=True)
target.write_text(json.dumps(out,ensure_ascii=False,indent=2)+"\n",encoding="utf-8")
print("V13_REPLAY_COMPLETE: calculation reproducible, not proof of predictive validity",flush=True)
