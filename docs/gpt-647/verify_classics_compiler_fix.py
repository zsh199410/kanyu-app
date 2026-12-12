"""Regression guard for the confirmed CI Swift type-check timeout."""
import json, subprocess
from pathlib import Path
root=Path(__file__).resolve().parents[2]
base="5a27ff121cb509b9dfa3b649fc4d1c0892133dcb"
p=json.loads((root/"docs/gpt-647/classics-compiler-fix.json").read_text())
assert p["path"]=="Sources/LocalClassicsResearchView.swift"
old=subprocess.check_output(["git","show",base+":"+p["path"]],cwd=root).decode("utf-8")
assert old.count(p["before"])==1
assert (root/p["path"]).read_text()==old.replace(p["before"],p["after"])
assert "results.flatMap" not in p["after"]
assert "for entry in results" in p["after"]
for field in ["entry.book","entry.chapter","entry.lineNumber","entry.source","entry.original","entry.paraphrase","entry.note","entry.sourceURL"]:
    assert field in p["after"],field
print("PASS exact report expression refactor; native compilation verified separately")
