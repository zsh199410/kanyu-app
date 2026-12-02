#!/usr/bin/env python3
"""Resource and source identity gate for the integrated native candidate.
Passing this gate is not approval of the appearance or release.
"""
import argparse
import hashlib
import json
from pathlib import Path
import re
import subprocess

root = Path(__file__).resolve().parents[2]
ap = argparse.ArgumentParser()
ap.add_argument("--bundle", type=Path)
args = ap.parse_args()
archive = root / "handoff/v3/recovered-20261202"
manifest = json.loads((archive / "intake-verification.json").read_text())
resources = root / "Resources/V3Art"
allowed = set(re.findall(r'"(lv_[^"]+|[RO]\d{2}_[^"]+)"', (root/"Sources/V3ArtCache.swift").read_text()))
actual = {p.stem for p in resources.glob("*.png")}
assert len(allowed) == len(actual) == 124 and allowed == actual, (actual-allowed, allowed-actual)
pins = json.loads((root/"design/v3/new-file-blobs.json").read_text())
for asset in manifest["assets"]:
    p = resources / (asset["id"] + ".png")
    data = p.read_bytes()
    assert data == (archive / asset["path"]).read_bytes(), p
    assert hashlib.sha256(data).hexdigest() == asset["sha256"], p
    path = str(p.relative_to(root))
    assert pins[path] == asset["git_blob_sha1"], path
    assert subprocess.check_output(["git", "hash-object", str(p)], cwd=root, text=True).strip() == pins[path], path
assert len(manifest["assets"]) == 30
for name in sorted(allowed):
    source = resources / (name+".png")
    data = source.read_bytes()
    assert data.startswith(b"\x89PNG\r\n\x1a\n"), source
    if args.bundle:
        assert (args.bundle / "V3Art" / source.name).read_bytes() == data, source
print("PASS: 124 registered V3 PNGs; 30 exact archive and pinned refinement originals" + ("; exact app bundle bytes" if args.bundle else "") + "; visual approval pending")
