#!/usr/bin/env python3
"""Exact refinement source/blob/bundle identity. This is not visual approval."""
import argparse, hashlib, json, struct, zlib
from pathlib import Path
root = Path(__file__).resolve().parents[2]
ap = argparse.ArgumentParser()
ap.add_argument("--bundle", type=Path)
args = ap.parse_args()
manifest = json.loads((root/"design/v5/refined-candidates-20261202.json").read_text())
prior = {(a["theme"], a["role"]): a for a in json.loads((root/"design/v5/theme-candidate-imported.json").read_text())["assets"]}
pins = json.loads((root/"design/v3/new-file-blobs.json").read_text())
folder = root/"Resources/V3ThemeArtwork/Refined/V3ThemeArtwork"
items = manifest["candidates"]
assert manifest["summary"] == {"received":24,"pass":12,"reject":12}
assert len(items) == 12 and len(manifest["rejected"]) == 12
assert len({(x["theme"],x["role"]) for x in items}) == 12
assert len({x["candidateBlob"] for x in items}) == 12
assert sum(x["role"]=="texture" for x in items) == 4
assert set(folder.glob("*.png")) == {folder/Path(x["candidatePath"]).name for x in items}
for x in items:
    name = "v5-%s-%s.png" % (x["theme"],x["role"])
    assert Path(x["candidatePath"]).name == name and x["verdict"] == "PASS"
    old = prior[x["theme"],x["role"]]
    assert old["gitBlob"] == x["existingBlob"] and old["sha256"] == x["existingSha256"]
    assert old["outputPixels"] == x["requiredOutput"] == x["candidateSize"]
    p = folder/name
    b = p.read_bytes()
    assert len(b) == x["candidateBytes"] and hashlib.sha256(b).hexdigest() == x["candidateSha256"]
    blob = hashlib.sha1(("blob %d\0" % len(b)).encode()+b).hexdigest()
    assert blob == x["candidateBlob"] == pins[str(p.relative_to(root))]
    assert b[:8] == b"\x89PNG\r\n\x1a\n"
    i=8; chunks=[]
    while i < len(b):
        assert i+12 <= len(b)
        n=struct.unpack(">I",b[i:i+4])[0]
        assert i+12+n <= len(b)
        kind=b[i+4:i+8]; data=b[i+8:i+8+n]
        assert zlib.crc32(kind+data)&0xffffffff == struct.unpack(">I",b[i+8+n:i+12+n])[0]
        if kind==b"IHDR":
            assert n==13
            w,h,depth,color,*_=struct.unpack(">IIBBBBB",data)
            assert [w,h]==x["candidateSize"] and depth==8
            assert color==(6 if x["candidateMode"]=="RGBA" else 2)
            if x["alphaRequired"]:
                assert color==6 and x["candidateAlphaZero"]>0 and x["candidateAlphaPartial"]>0
        chunks.append(kind); i+=12+n
        if kind==b"IEND":
            assert n==0 and i==len(b);break
    assert chunks[0]==b"IHDR" and b"IDAT" in chunks and chunks[-1]==b"IEND"
    if args.bundle:
        assert (args.bundle/"V3ThemeArtwork/Refined/V3ThemeArtwork"/name).read_bytes()==b
print("PASS: 12 exact refinement candidates; 8 active for review, 4 textures held for seam review; no visual approval")
