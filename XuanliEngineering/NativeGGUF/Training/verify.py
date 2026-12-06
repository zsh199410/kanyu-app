"""Offline training-data gate. No private profiles or quarantined imports."""
import argparse
import collections
import hashlib
import json
from pathlib import Path

ROOT=Path(__file__).resolve().parent
POLICY=json.loads((ROOT/"model-policy.json").read_text(encoding="utf-8"))
QUOTES={
 "shangshu:hongfan:five":"五行：一曰水，二曰火，三曰木，四曰金，五曰土。",
 "zhouyi:tuan:qian":"大哉乾元，萬物資始，乃統天。",
 "zhouyi:tuan:kun":"牝馬地類，行地無疆，柔順利貞。",
}

def validate(path, smoke=False):
    raw=Path(path).read_bytes()
    rows=[json.loads(line) for line in raw.decode("utf-8").splitlines() if line.strip()]
    ids=set()
    fingerprints=set()
    groups={}
    counts=collections.Counter()
    for row in rows:
        ident=row["id"]
        domain=row["domain"]
        split=row["split"]
        if ident in ids or domain not in POLICY["training"]["domains"] or split not in ("train","eval"):
            raise ValueError(f"duplicate ID or invalid domain/split: {ident}")
        ids.add(ident)
        if row["case_group"] in groups and groups[row["case_group"]]!=split:
            raise ValueError(f"case group leaks across train/eval: {ident}")
        groups[row["case_group"]]=split
        if not smoke and (row.get("review_status")!="approved" or not row.get("review_receipt") or not row.get("rights_receipt")):
            raise ValueError(f"review/rights receipt missing: {ident}")
        if row.get("origin") not in ("synthetic_behavior_example_no_personal_data","approved_public_domain_example_no_personal_data"):
            raise ValueError(f"disallowed origin: {ident}")
        messages=row["messages"]
        if [m["role"] for m in messages]!=["system","user","assistant"] or not all(isinstance(m["content"],str) and m["content"].strip() for m in messages):
            raise ValueError(f"invalid messages: {ident}")
        fingerprint=hashlib.sha256("".join(messages[1]["content"].split()).encode()).hexdigest()
        if fingerprint in fingerprints:
            raise ValueError(f"duplicate prompt: {ident}")
        fingerprints.add(fingerprint)
        if domain=="citation":
            answer=json.loads(messages[-1]["content"])
            if not isinstance(answer,list) or len(answer)>4:
                raise ValueError(f"invalid citation structure: {ident}")
            for item in answer:
                if set(item)!={"sourceID","quote","explanation"} or item["sourceID"] not in QUOTES or item["quote"]!=QUOTES[item["sourceID"]] or not item["explanation"]:
                    raise ValueError(f"unapproved or non-exact citation: {ident}")
        counts[(domain,split)]+=1
    for domain in POLICY["training"]["domains"]:
        for split in ("train","eval"):
            need=1 if smoke else POLICY["training"]["minimum_reviewed_"+split+"_per_domain"]
            if counts[(domain,split)]<need:
                raise ValueError(f"insufficient {domain}/{split}: {counts[(domain,split)]} < {need}")
    return rows,{"sha256":hashlib.sha256(raw).hexdigest(),"rows":len(rows),"counts":{f"{d}/{s}":n for (d,s),n in sorted(counts.items())},"scope":"draft smoke only" if smoke else "review metadata gate only; independent quality review still required"}

if __name__=="__main__":
    p=argparse.ArgumentParser()
    p.add_argument("dataset",type=Path)
    p.add_argument("--smoke",action="store_true")
    a=p.parse_args()
    _,receipt=validate(a.dataset,a.smoke)
    print(json.dumps(receipt,ensure_ascii=False,indent=2))
