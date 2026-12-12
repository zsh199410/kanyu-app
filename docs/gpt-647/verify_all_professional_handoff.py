"""Require exact union of the reviewed source trees; do not silently waive historical gates."""
import json, subprocess
from pathlib import Path
root=Path(__file__).resolve().parents[2]
def tree(ref):
    raw=subprocess.check_output(["git","ls-tree","-r","-z",ref],cwd=root)
    result={}
    for item in raw.split(b"\0"):
        if not item: continue
        meta,path=item.split(b"\t",1)
        mode,kind,sha=meta.decode().split()
        assert kind=="blob", (kind,path)
        result[path.decode()]=sha
    return result
main="4daba46916553dd7d3ea9a2d63aa951b4b2f1427"
pro="f67d8006e9c0c25ac65c6b723cca35e3db7fde1c"
m=json.loads((root/"docs/gpt-647/all-professional-handoff-manifest.json").read_text())
assert m["main"]==main and m["professional"]==pro
a,b,h=tree(main),tree(pro),tree("HEAD")
diff=[{"path":p,"main":a.get(p),"professional":b.get(p)} for p in sorted(a.keys()|b.keys()) if a.get(p)!=b.get(p)]
assert m["delta"]==diff
expected=dict(b)
expected[".github/workflows/build647-upgrade-batch1.yml"]=a[".github/workflows/build647-upgrade-batch1.yml"]
extra={"docs/gpt-647/verify_candidate_ipa.py",".github/workflows/build647-all-professional-validation.yml","docs/gpt-647/all-professional-handoff-manifest.json","docs/gpt-647/verify_all_professional_handoff.py","docs/gpt-647/MUSE-HANDOFF-20261212.md"}
assert h["docs/gpt-647/verify_candidate_ipa.py"]=="7a1e3a06a85550a3c6b01d2016aa12d530857f26"
assert set(h)==set(expected)|extra,(set(h)-set(expected)-extra,set(expected)-set(h))
for path,sha in expected.items():
    if path=="docs/gpt-647/BaziEvidenceKit.md":
        original=subprocess.check_output(["git","show",pro+":"+path],cwd=root)
        assert original.count(b"\n  \n")==3
        cleaned=original.replace(b"\n  \n",b"\n\n")
        assert (root/path).read_bytes()==cleaned,path
    else:
        assert h[path]==sha,path
print("PASS exact union; original candidate workflow restored, every professional source/test blob preserved")
