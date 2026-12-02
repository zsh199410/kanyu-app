#!/usr/bin/env python3
"""Stage exactly the new 60-image candidate set without replacing frozen V5 art.
Default is read-only preflight. --apply writes only the new namespace and pins.
No commit, push, formal approval, or IPA release is implied by this command.
"""
import argparse
import hashlib
import json
import os
from pathlib import Path
import struct
import subprocess
import zipfile
import zlib

ROOT = Path(__file__).resolve().parents[2]
DEST = ROOT / "Resources/V3ThemeArtwork"
RECEIPT = DEST / "candidate-intake-receipt.json"
PINS = ROOT / "design/v3/new-file-blobs.json"
IMPORTED = ROOT / "design/v5/theme-candidate-imported.json"
THEMES = ("song", "night", "celadon", "collection")
ROLES = ("landscape", "emblem", "person-object", "book-cover-art", "texture",
         "flourish", "glyph-bazi", "glyph-ziwei", "glyph-palm", "glyph-face",
         "glyph-survey", "nav-home", "nav-measure", "nav-reports", "nav-profiles")
SHA = lambda b: hashlib.sha256(b).hexdigest()
def blob(b):
    return hashlib.sha1(("blob %d\0" % len(b)).encode() + b).hexdigest()
def verify_png(b, expected):
    assert b[:8] == b"\x89PNG\r\n\x1a\n", "Not PNG"
    pos = 8
    seen = []
    while pos < len(b):
        assert pos + 12 <= len(b)
        n = struct.unpack(">I", b[pos:pos+4])[0]
        kind = b[pos+4:pos+8]
        data = b[pos+8:pos+8+n]
        assert pos+12+n <= len(b)
        assert zlib.crc32(kind + data) & 0xffffffff == struct.unpack(">I", b[pos+8+n:pos+12+n])[0]
        if kind == b"IHDR":
            assert len(data) == 13
            w,h,depth,color,*_ = struct.unpack(">IIBBBBB",data)
            assert [w,h] == expected and depth == 8 and color == 6
        seen.append(kind)
        pos += n+12
        if kind == b"IEND":
            assert n == 0 and pos == len(b)
            break
    assert seen[0] == b"IHDR" and b"IDAT" in seen and seen[-1] == b"IEND"
def manifest(raw):
    receipt = json.loads(RECEIPT.read_text())
    assert SHA(raw) == receipt["manifestSha256"], "Manifest identity mismatch"
    items = json.loads(raw)["assets"]
    assert len(items) == 60
    assert {(x["theme"],x["role"]) for x in items} == {(t,r) for t in THEMES for r in ROLES}
    assert len({x["sha256"] for x in items}) == 60
    return items
def verify_items(items, get):
    pending = {}
    original = json.loads((ROOT/"design/v5/asset-manifest.json").read_text())
    originals = {x["path"]:x for x in original["assets"]}
    for item in items:
        name = "v5-%s-%s.png" % (item["theme"],item["role"])
        source = "Resources/V5Artwork/"+name
        assert item["path"] == source
        expected = originals[source]
        assert item["alphaRequired"] == expected["alphaRequired"]
        assert all(a >= b for a,b in zip(item["outputPixels"], expected["minimumPixels"]))
        b = get(item)
        assert SHA(b) == item["sha256"] and blob(b) == item["gitBlob"] and len(b) == item["bytes"], name
        verify_png(b, item["outputPixels"])
        pending[DEST/name] = b
    return pending
def verify_tree(bundle=None):
    raw = IMPORTED.read_bytes()
    items = manifest(raw)
    candidate = verify_items(items, lambda x: (DEST/Path(x["path"]).name).read_bytes())
    assert set(DEST.glob("*.png")) == set(candidate)
    pins = json.loads(PINS.read_text())
    for p,b in candidate.items():
        assert pins[str(p.relative_to(ROOT))] == blob(b), p
        if bundle:
            assert (bundle/"V3ThemeArtwork"/p.name).read_bytes() == b, p
    print("PASS: 60 candidate PNG bytes, manifest, CRC, dimensions, immutable pins" + (", actual app bundle" if bundle else "") + "; visual approval remains pending")
def main():
    ap=argparse.ArgumentParser()
    ap.add_argument("archive",nargs="?",type=Path)
    ap.add_argument("--apply",action="store_true")
    ap.add_argument("--verify-tree",action="store_true")
    ap.add_argument("--bundle",type=Path)
    a=ap.parse_args()
    if a.verify_tree:
        assert not a.archive and not a.apply
        verify_tree(a.bundle)
        return
    assert a.archive and not a.bundle
    r=json.loads(RECEIPT.read_text())
    data=a.archive.read_bytes()
    assert len(data)==r["archiveBytes"] and SHA(data)==r["archiveSha256"], "Archive identity mismatch"
    with zipfile.ZipFile(a.archive) as z:
        assert z.testzip() is None
        assert len(z.namelist())==len(set(z.namelist()))
        raw=z.read("candidate-manifest.json")
        items=manifest(raw)
        pending=verify_items(items,lambda x:z.read(x["path"]))
    pins=json.loads(PINS.read_text())
    for p,b in pending.items():
        assert not p.is_symlink()
        assert not p.exists() or p.read_bytes()==b, "Refuse collision: "+str(p)
        k=str(p.relative_to(ROOT))
        assert k not in pins or pins[k]==blob(b)
        pins[k]=blob(b)
    assert not IMPORTED.exists() or IMPORTED.read_bytes()==raw
    assert set(DEST.glob("*.png")) <= set(pending)
    print("Preflight PASS: 60 candidate PNGs; exact archive and manifest hashes; old V5 art is untouched")
    if not a.apply:
        return
    branch=subprocess.check_output(["git","branch","--show-current"],cwd=ROOT,text=True).strip()
    assert branch=="gpt/v5-theme-candidate-intake-20261202", "Use the isolated intake branch"
    prior=PINS.read_bytes()
    created=[]
    try:
        for p,b in pending.items():
            if not p.exists():
                with p.open("xb") as f: f.write(b)
                created.append(p)
        if not IMPORTED.exists():
            with IMPORTED.open("xb") as f: f.write(raw)
            created.append(IMPORTED)
        PINS.write_text(json.dumps(pins,indent=2)+"\n")
        verify_tree()
    except BaseException:
        for p in reversed(created): p.unlink(missing_ok=True)
        PINS.write_bytes(prior)
        raise
    print("Files staged in working tree, not committed. Review diff, commit, push, run candidate CI.")
if __name__=="__main__":
    main()
