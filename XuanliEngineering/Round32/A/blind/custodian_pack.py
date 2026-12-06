#!/usr/bin/env python3
"""Custodian-only packer. Do not send private files to the prediction operator.
No case discovery or prediction; source reviews remain human responsibilities."""
import argparse
import collections
import hashlib
import hmac
import os
import pathlib
import secrets
import sys
import unicodedata

sys.dont_write_bytecode = True
sys.path.insert(0,str(pathlib.Path(__file__).resolve().parent))
import runner as r

REPO = r.A.parents[2]
INPUT_FIELDS = {"pillars","day_master","birth_year","qiyun_year","dayun","target_year","gender"}
REVIEW_FIELDS = {"birth_time_verified","outcome_year_verified","historical_public_record",
                 "prior_subject_exclusion_reviewed","negative_year_coverage_verified",
                 "independent_review"}
ROW_FIELDS = INPUT_FIELDS | {"subject","type","facts","birth_source_refs","outcome_source_refs","review"}
def normalize(name):
    r.require(isinstance(name,str) and name.strip(),"canonical subject required")
    return "".join(unicodedata.normalize("NFKC",name).casefold().split())
def known_subjects():
    names=set()
    for file in ("g14_preregistered.json","g14_preregistered_v12.json"):
        for row in r.load(r.A/"legacy/tools/tests"/file)["cases"]:
            if isinstance(row.get("person"),str):names.add(normalize(row["person"]))
    return names
def package(doc):
    r.require(set(doc)=={"schema","study_id","sampling_policy_ref","review_log_ref","cases"},"private collection envelope")
    r.require(doc["schema"]=="G14-custodian-collection-1" and doc["study_id"]=="G14-BLIND-01","study ID")
    for field in ("sampling_policy_ref","review_log_ref"):
        r.require(isinstance(doc[field],str) and doc[field].strip(),"private sampling/review log required")
    cases=doc["cases"]
    r.require(type(cases) is list and len(cases)==r.N,"exact 60 eligible cases; no partial release")
    excluded=known_subjects()
    names=set()
    inputs=[];answers=[];index=[]
    salt=secrets.token_bytes(32)
    subject_secret=secrets.token_bytes(32)
    cases=list(cases);secrets.SystemRandom().shuffle(cases)
    for c in cases:
        r.require(set(c)==ROW_FIELDS,"private row schema")
        name=normalize(c["subject"])
        r.require(name not in excluded and name not in names,"known/duplicate canonical subject")
        names.add(name)
        review=c["review"]
        r.require(set(review)==REVIEW_FIELDS,"review flags missing")
        r.require(all(review[k] is True for k in REVIEW_FIELDS-{"negative_year_coverage_verified"}),"source and independent review incomplete")
        r.require(c["type"] in ("positive","negative"),"not an eligible outcome")
        if c["type"]=="negative":
            r.require(review["negative_year_coverage_verified"] is True,"negative year coverage not verified")
        else:
            r.require(review["negative_year_coverage_verified"] is None,"positive case negative-coverage flag must be null")
        cid="B-"+secrets.token_hex(8)
        token=hmac.new(subject_secret,name.encode(),hashlib.sha256).hexdigest()
        inputs.append({"id":cid,**{k:c[k] for k in sorted(INPUT_FIELDS)}})
        answers.append({"id":cid,"subject_token":token,"type":c["type"],"facts":c["facts"],
                        "birth_source_refs":c["birth_source_refs"],"outcome_source_refs":c["outcome_source_refs"],
                        "independent_review":True})
        index.append({"id":cid,"subject":c["subject"],"review":review})
    key={"schema":"G14-key-1","study_id":"G14-BLIND-01","salt":salt.hex(),"cases":answers}
    anonymous={"schema":"G14-blind-1","study_id":"G14-BLIND-01",
               "custodian_commitment":r.digest(key),"cases":inputs}
    r.validate_inputs(anonymous)
    r.validate_reveal(anonymous,key)
    public={"schema":"G14-handoff-1","study_id":"G14-BLIND-01",
            "input_sha256":r.digest(anonymous),"key_commitment":r.digest(key),
            "eligible_count":len(inputs),"protocol_sha256":hashlib.sha256((r.HERE/"PROTOCOL.md").read_bytes()).hexdigest(),
            "runner_sha256":hashlib.sha256((r.HERE/"runner.py").read_bytes()).hexdigest(),
            "rule_source_sha256":r.verify_sources(),
            "independence_verified_by_software":False,
            "note":"Only inputs.json and manifest.json may be transferred before prediction lock. External review and timestamp are required."}
    private={"schema":"G14-private-index-1","sampling_policy_ref":doc["sampling_policy_ref"],
             "review_log_ref":doc["review_log_ref"],"cases":index}
    return anonymous,key,public,private
def write_package(doc,dest):
    dest=pathlib.Path(dest).resolve()
    r.require(not dest.is_relative_to(REPO.resolve()),"output must be outside the Git checkout")
    r.require(not dest.exists(),"refusing to overwrite custody package")
    inp,key,pub,idx=package(doc)
    # All validation completes before any files are written. Private output
    # outside checkout, permissions restricted on POSIX. Do not zip parent.
    dest.mkdir(mode=0o700,parents=False)
    private=dest/"PRIVATE_DO_NOT_SHARE";private.mkdir(mode=0o700)
    handoff=dest/"SHARE_ONLY_THIS";handoff.mkdir(mode=0o700)
    for directory,name,obj in [(private,"answer-key.json",key),(private,"identity-index.json",idx),
                               (handoff,"inputs.json",inp),(handoff,"manifest.json",pub)]:
        p=directory/name
        fd=os.open(p,os.O_WRONLY|os.O_CREAT|os.O_EXCL,0o600)
        with os.fdopen(fd,"w",encoding="utf-8") as f:
            f.write(r.canon(obj).decode()+"\n")
    return pub
def main():
    p=argparse.ArgumentParser();p.add_argument("private_collection");p.add_argument("output_directory");args=p.parse_args()
    private_path=pathlib.Path(args.private_collection).resolve()
    r.require(not private_path.is_relative_to(REPO.resolve()),"private collection must stay outside checkout")
    pub=write_package(r.load(private_path),args.output_directory)
    print("INPUT_SHA256",pub["input_sha256"])
    print("KEY_COMMITMENT",pub["key_commitment"])
    print("Transfer SHARE_ONLY_THIS only; keep private source files and answer key offline.")
if __name__=="__main__":main()
