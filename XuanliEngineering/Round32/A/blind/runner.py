#!/usr/bin/env python3
"""Two-stage research harness; never a proof of independent custody by itself.
Predict reads only anonymized inputs, not labels. Reveal is a separate stage.
Frozen v1.2/v1.3 and R8/R9 are untouched. New gates are separately named."""
import argparse
import collections
import hashlib
import json
import math
import pathlib
import re
import sys

HERE = pathlib.Path(__file__).resolve().parent
A = HERE.parent
sys.dont_write_bytecode = True
sys.path[:0] = [str(A/"legacy/app"), str(A/"v13")]
N = 60
CLASSES = {"婚","子女","学业/声名","财","事业/名声","体制/名分","变动/迁徙","人身"}
RELATED = {
    frozenset(x) for x in [
        ("学业/声名","事业/名声"),("事业/名声","体制/名分"),
        ("事业/名声","变动/迁徙"),("财","事业/名声"),
        ("人身","破耗"),("人身","暗损"),("破耗","暗损")]}
EVENTS = CLASSES | {"守年/平年","破耗","暗损","证据不足"}
STEMS="甲乙丙丁戊己庚辛壬癸"
BRANCHES="子丑寅卯辰巳午未申酉戌亥"
GZ={STEMS[i%10]+BRANCHES[i%12] for i in range(60)}
OLD_PILLARS=set("""己卯 丙子 庚寅 辛巳
己卯 丁丑 癸丑 乙卯
癸巳 丙辰 壬申 癸卯
己卯 丁卯 丙申 甲午
癸巳 甲子 丁酉 甲辰
丁亥 庚戌 己巳 庚午
甲辰 丙子 己未 辛未
丁卯 庚戌 辛卯 甲午
甲戌 乙亥 辛卯 己丑
辛巳 辛丑 己巳 甲戌
戊戌 甲寅 丁卯 癸卯""".splitlines())
PIN = {
    "legacy/app/zuogong.py":"9911f0cd780a45f52c3d28c0bd6ce836032a4da16d618e0017930937fe829c72",
    "legacy/app/bazi_rules.py":"107b5b0a65f73358520280402a1be6afedb98303c4f2a1a95416ff9451449145",
}
def require(ok,msg):
    if not ok: raise ValueError(msg)
def canon(obj):
    return json.dumps(obj,ensure_ascii=False,sort_keys=True,separators=(",",":"),allow_nan=False).encode()
def digest(obj):
    return hashlib.sha256(canon(obj)).hexdigest()
def load(p):
    return json.loads(pathlib.Path(p).read_text(encoding="utf-8"))
def save(p,obj):
    path=pathlib.Path(p)
    require(not path.exists(),"refusing to overwrite existing receipt")
    path.write_text(json.dumps(obj,ensure_ascii=False,indent=2,allow_nan=False)+"\n",encoding="utf-8")
def hex64(x):
    return isinstance(x,str) and re.fullmatch(r"[0-9a-f]{64}",x) is not None
def intlike(x):
    return type(x) is int
def verify_sources():
    for rel,h in PIN.items():
        require(hashlib.sha256((A/rel).read_bytes()).hexdigest()==h,"frozen source mismatch "+rel)
    return {rel:hashlib.sha256((A/rel).read_bytes()).hexdigest() for rel in
            (*PIN,"v13/zuogong_v13.py","legacy/tools/tests/test_g14_zuogong.py")}
def validate_inputs(doc):
    require(set(doc)=={"schema","study_id","custodian_commitment","cases"},"input envelope fields")
    require(doc["schema"]=="G14-blind-1" and doc["study_id"]=="G14-BLIND-01","study ID")
    require(hex64(doc["custodian_commitment"]),"missing salted key commitment")
    cases=doc["cases"]
    require(type(cases) is list and len(cases)==N,"exact 60 cases required; no partial holdout")
    ids=set(); seen=set()
    for c in cases:
        require(set(c)=={"id","pillars","day_master","birth_year","qiyun_year","dayun","target_year","gender"},"input must not contain identity/labels/notes")
        cid=c["id"]; require(isinstance(cid,str) and re.fullmatch(r"B-[0-9a-f]{16}",cid),"opaque blind ID")
        require(cid not in ids,"duplicate ID");ids.add(cid)
        p=c["pillars"]
        require(type(p) is list and len(p)==4 and all(x in GZ for x in p),"invalid pillars")
        fp=" ".join(p)
        require(fp not in OLD_PILLARS and fp not in seen,"known or duplicate chart")
        seen.add(fp)
        require(c["gender"]=="M" and c["day_master"]==p[2][0],"current mapping restricted to male examples")
        b,q,y=c["birth_year"],c["qiyun_year"],c["target_year"]
        require(all(intlike(x) for x in (b,q,y)) and 1800<=b<=y<=2025 and y-b<=120 and b<=q<=b+15,"historical year bounds")
        du=c["dayun"];require(type(du) is list and 1<=len(du)<=13,"dayun")
        for i,row in enumerate(du):
            require(type(row) is list and len(row)==2 and row[0] in GZ and intlike(row[1]) and row[1]==q+10*i,"dayun sequence")
    return cases
def to_chart(c):
    return {"四柱":dict(zip(("年柱","月柱","日柱","时柱"),c["pillars"])),
            "日主":c["day_master"],"birth_year":c["birth_year"],"qiyun_year":c["qiyun_year"],
            "大运":[{"干支":g,"起年":y} for g,y in c["dayun"]],"gender":c["gender"]}
def predict(doc):
    cases=validate_inputs(doc);sources=verify_sources()
    import zuogong as frozen
    import zuogong_v13 as candidate
    require(frozen.RULES_VERSION=="1.2" and candidate.RULES_VERSION=="1.3","rules version")
    rows=[]
    for c in cases:
        ch=to_chart(c);y=c["target_year"]
        a=frozen.run_case(ch,y);b=candidate.run_case(ch,y)
        require(b["control"]==a["control"],"control drift")
        rows.append({"id":c["id"],"v12":a["zuogong"],"v13":b["zuogong"],"control":a["control"]})
    return {"schema":"G14-predictions-1","input_sha256":digest(doc),
            "custodian_commitment":doc["custodian_commitment"],"source_sha256":sources,"rows":rows}
def validate_reveal(doc,key):
    require(set(key)=={"schema","study_id","salt","cases"} and key["schema"]=="G14-key-1" and key["study_id"]==doc["study_id"],"key envelope")
    require(hex64(key["salt"]),"32-byte random salt required")
    require(digest(key)==doc["custodian_commitment"],"revealed key does not match commitment")
    inputs={c["id"]:c for c in doc["cases"]}
    seen=set(); subjects=set(); counts=collections.Counter()
    for c in key["cases"]:
        require(set(c)=={"id","subject_token","type","facts","birth_source_refs","outcome_source_refs","independent_review"},"key row fields")
        cid=c["id"];require(cid in inputs and cid not in seen,"unknown or duplicate answer ID");seen.add(cid)
        token=c["subject_token"];require(hex64(token) and token not in subjects,"one case per individual");subjects.add(token)
        require(c["independent_review"] is True,"independent adjudication required")
        for field in ("birth_source_refs","outcome_source_refs"):
            refs=c[field];require(type(refs) is list and len(set(refs))>=2 and all(isinstance(x,str) and len(x.strip())>=8 for x in refs),"two distinct source references required")
        t=c["type"];require(t in {"positive","negative"},"no pending/unknown cases")
        counts[t]+=1
        facts=c["facts"];require(type(facts) is list,"facts list")
        require((t=="positive" and len(facts)>0) or (t=="negative" and not facts),"answer population")
        fact_keys=set()
        for f in facts:
            require(set(f)=={"event_class","person","year"} and f["event_class"] in CLASSES and f["year"]==inputs[cid]["target_year"] and isinstance(f["person"],str) and f["person"].strip(),"normalized public fact")
            k=(f["event_class"],f["person"],f["year"]);require(k not in fact_keys,"duplicate fact");fact_keys.add(k)
    require(seen==set(inputs) and counts=={"positive":40,"negative":20},"fixed 40 positive/20 negative")
    return {c["id"]:c for c in key["cases"]}
def score_slot(j,c,used,strict):
    """Mirror R8 from frozen code, except explicit zero-credit abstention in
    separately versioned blind metrics. Historical scorer is not modified."""
    ec=j["event_class"]; require(ec in EVENTS,"unknown class")
    if strict and ec=="证据不足":return 0.0
    if c["type"]=="negative":
        return 0.0 if ec in CLASSES else 1.0 if ec=="守年/平年" else 0.5
    score=0.0
    for idx,f in enumerate(c["facts"]):
        if idx in used or j["year"]!=f["year"] or j["person"]!=f["person"]:continue
        if ec==f["event_class"]:
            score=0.5 if ec=="人身" else 1.0;used.add(idx);break
        if frozenset((ec,f["event_class"])) in RELATED and ec!=f["event_class"]:
            score=0.5;used.add(idx);break
    return min(score,0.5) if j.get("luoshi")=="半落实" else score
def metrics(rows,keys,arm,years):
    total=0.0; legacy=0.0; n=0; ab=0; neg_fp=0; neg_n=0
    specificity=[0,0]; legacy_specificity=[0,0]; legacy_fp=0
    coverage=collections.defaultdict(lambda:[0,0]); per={}
    for row in rows:
        c=keys[row["id"]];used=set();legacy_used=set();ss=[]
        js=row[arm];require(type(js) is list and len(js)==3,"three slots")
        for index,j in enumerate(js):
            require(j["year"]==years[row["id"]] and isinstance(j.get("basis"),str) and j["basis"],"year/basis mismatch")
            s=score_slot(j,c,used,True);ls=score_slot(j,c,legacy_used,False);ss.append(s)
            total+=s;legacy+=ls;n+=1
            ec=j["event_class"]; abst=ec=="证据不足"
            ab+=abst
            for stratum in ("all",c["type"],"J"+str(index+1)):
                coverage[stratum][0]+=not abst;coverage[stratum][1]+=1
            if ec in CLASSES-{"人身"}:
                specificity[0]+=s==1.0;specificity[1]+=1
            if ec not in {"人身","守年/平年"}:
                legacy_specificity[0]+=ls==1.0;legacy_specificity[1]+=1
            if c["type"]=="negative":
                neg_n+=1;neg_fp+=ec in CLASSES;legacy_fp+=ls==0
        per[row["id"]]=ss
    return {"strict_score":total,"legacy_R8_score":legacy,"n":n,"abstentions":ab,
            "actual_concrete_negative_fp":[neg_fp,neg_n],"legacy_R9c_zero_scores":[legacy_fp,neg_n],
            "specific_claim_full_hits":specificity,"legacy_R9b_denominator":legacy_specificity,
            "coverage":dict(coverage),"per_case_strict":per}
def evaluate(doc,pred,key,locked_prediction_sha):
    cases=validate_inputs(doc)
    require(hex64(locked_prediction_sha) and digest(pred)==locked_prediction_sha,"prediction receipt must match separately locked hash")
    require(pred["schema"]=="G14-predictions-1" and pred["input_sha256"]==digest(doc) and pred["custodian_commitment"]==doc["custodian_commitment"],"prediction/input mismatch")
    require(pred["source_sha256"]==verify_sources(),"prediction source drift")
    keys=validate_reveal(doc,key)
    # Recompute from inputs only; detects edited prediction rows.
    require(pred==predict(doc),"prediction mismatch")
    rows=pred["rows"];years={c["id"]:c["target_year"] for c in cases}
    m={a:metrics(rows,keys,a,years) for a in ("v12","v13","control")}
    a=m["v13"];b=m["control"]
    h,d=a["specific_claim_full_hits"];fp,neg=a["actual_concrete_negative_fp"]
    gates={"strict_rate_gt_control":a["strict_score"]>b["strict_score"],
           "specificity_ge_half":d>0 and 2*h>=d,
           "actual_negative_fp_le_third":3*fp<=neg,
           "coverage_ge_two_thirds_each":all(3*x>=2*y for x,y in a["coverage"].values())}
    return {"schema":"G14-blind-report-1","input_sha256":digest(doc),"prediction_sha256":digest(pred),
            "key_commitment":digest(key),"metrics":m,"additional_blind_gates":gates,
            "numerical_gates_pass":all(gates.values()),"custody_independence_verified":False,
            "production_approved":False,"note":"independent custodian must externally verify pre-reveal timestamps, provenance, sampling and independence; numerical result is not predictive evidence by itself"}
def main():
    p=argparse.ArgumentParser();sub=p.add_subparsers(dest="cmd",required=True)
    c=sub.add_parser("commit-key");c.add_argument("key")
    c=sub.add_parser("predict");c.add_argument("inputs");c.add_argument("output")
    c=sub.add_parser("evaluate");c.add_argument("inputs");c.add_argument("predictions");c.add_argument("key");c.add_argument("locked_prediction_sha");c.add_argument("output")
    args=p.parse_args()
    if args.cmd=="commit-key":print(digest(load(args.key)));return
    doc=load(args.inputs)
    if args.cmd=="predict":obj=predict(doc)
    else:obj=evaluate(doc,load(args.predictions),load(args.key),args.locked_prediction_sha)
    save(args.output,obj);print("RECEIPT_SHA256",digest(obj))
if __name__=="__main__":main()
