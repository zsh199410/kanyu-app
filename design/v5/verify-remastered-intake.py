#!/usr/bin/env python3
"""Verify all staged remasters; this is not visual or runtime approval."""
import argparse, hashlib, json, pathlib, struct, subprocess, zlib
root = pathlib.Path(__file__).resolve().parents[2]
parser = argparse.ArgumentParser()
parser.add_argument("--bundle", type=pathlib.Path)
args = parser.parse_args()
manifest = json.loads((root / "design/v5/remastered-intake-20261202.json").read_text())
assets = manifest["assets"]
assert len(assets) == len({a["name"] for a in assets}) == 16
for a in assets:
    path = root / a["path"]
    assert path.is_file() and not path.is_symlink(), a["path"]
    data = path.read_bytes()
    assert len(data) == a["bytes"] and hashlib.sha256(data).hexdigest() == a["sha256"], a["name"]
    assert subprocess.check_output(["git","hash-object",str(path)], cwd=root, text=True).strip() == a["blob"], a["name"]
    assert data[:8] == b"\x89PNG\r\n\x1a\n", a["name"]
    assert struct.unpack(">II", data[16:24]) == tuple(a["pixels"]), a["name"]
    assert (data[25] in (4,6)) == a["alpha"], a["name"]
    pos = 8
    while pos < len(data):
        n = struct.unpack(">I",data[pos:pos+4])[0]
        end = pos + 12 + n
        assert end <= len(data), a["name"]
        assert zlib.crc32(data[pos+4:end-4]) & 0xffffffff == struct.unpack(">I",data[end-4:end])[0], a["name"]
        kind = data[pos+4:pos+8]
        pos = end
        if kind == b"IEND":
            break
    assert kind == b"IEND" and pos == len(data), a["name"]
    if args.bundle:
        relative = pathlib.Path(a["path"]).relative_to("Resources")
        assert (args.bundle / relative).read_bytes() == data, a["name"]
    print("PASS", a["name"], a["sha256"])
print("16/16 staged PNG byte, CRC, geometry and blob checks passed; no visual/runtime activation claim.")
