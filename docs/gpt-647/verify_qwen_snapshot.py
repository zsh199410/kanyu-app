#!/usr/bin/env python3
"""Developer-only Qwen asset preflight. No model or personal-data download/upload."""
import argparse
import hashlib
import json
import re
import tempfile
import urllib.request
from pathlib import Path

MODEL = "mlx-community/Qwen3.5-2B-MLX-4bit"
REVISION = "93760be4f1f69842a46bc13dbdc0f19e291392a3"
WEIGHT_SHA256 = "713fe7e5d3c3965f7106b0d0ee17615f7869c23c8d327996df8c1196fbcf07d5"
WEIGHT_BYTES = 1722271785
REQUIRED = frozenset({"config.json", "chat_template.jinja", "model.safetensors",
    "model.safetensors.index.json", "tokenizer.json", "tokenizer_config.json",
    "preprocessor_config.json", "processor_config.json", "video_preprocessor_config.json",
    "vocab.json"})
OPTIONAL = frozenset({"README.md", ".gitattributes"})


def require(condition, message):
    if not condition:
        raise ValueError(message)


def parse_metadata(meta, model=MODEL, revision=REVISION, required=REQUIRED,
                   weight_sha=WEIGHT_SHA256, weight_bytes=WEIGHT_BYTES):
    require(meta.get("id") == model or meta.get("modelId") == model, "model ID mismatch")
    require(meta.get("sha") == revision, "revision mismatch")
    rows = meta.get("siblings")
    require(isinstance(rows, list), "missing file metadata")
    out = {}
    for row in rows:
        name = row.get("rfilename")
        require(isinstance(name, str) and name in required | OPTIONAL, "unexpected file")
        require(name not in out, "duplicate file")
        size = row.get("size")
        require(type(size) is int and size > 0, "missing exact size: " + name)
        lfs = row.get("lfs")
        if lfs is not None:
            digest = lfs.get("sha256")
            require(lfs.get("size") == size and isinstance(digest, str)
                    and re.fullmatch(r"[0-9a-f]{64}", digest), "invalid LFS digest: " + name)
            out[name] = (size, "sha256", digest)
        else:
            digest = row.get("blobId")
            require(isinstance(digest, str) and re.fullmatch(r"[0-9a-f]{40}", digest),
                    "invalid Git blob digest: " + name)
            out[name] = (size, "git-sha1", digest)
    require(required <= out.keys(), "missing required file metadata")
    require(out.get("model.safetensors") == (weight_bytes, "sha256", weight_sha),
            "weight does not match independently recorded size/SHA256")
    return out


def fetch_metadata():
    # Explicit developer action. Fetch only bounded public metadata, never weights.
    url = "https://huggingface.co/api/models/" + MODEL + "/revision/" + REVISION + "?blobs=true"
    req = urllib.request.Request(url, headers={"Accept": "application/json"})
    with urllib.request.urlopen(req, timeout=30) as response:
        require(response.geturl() == url, "metadata redirected; review manually")
        raw = response.read(2_000_001)
    require(len(raw) <= 2_000_000, "oversized metadata")
    return json.loads(raw)


def verify_directory(root, records, required=REQUIRED):
    root = Path(root)
    require(root.is_dir() and not root.is_symlink(), "invalid model directory")
    actual = {p.name for p in root.iterdir()}
    require(required <= actual, "missing required local files")
    require(actual <= records.keys(), "unexpected/unverified local files")
    for name in sorted(actual):
        p = root / name
        require(p.is_file() and not p.is_symlink(), "not a regular file: " + name)
        size, kind, expected = records[name]
        require(p.stat().st_size == size, "size mismatch: " + name)
        h = hashlib.sha256() if kind == "sha256" else hashlib.sha1()
        if kind == "git-sha1":
            h.update(("blob " + str(size) + "\0").encode("ascii"))
        with p.open("rb") as src:
            for chunk in iter(lambda: src.read(1024 * 1024), b""):
                h.update(chunk)
        require(h.hexdigest() == expected, "digest mismatch: " + name)
    return len(actual)


def self_test():
    count = 0
    def check(label, fn, reject=False):
        nonlocal count
        try:
            fn()
        except ValueError:
            if not reject:
                raise
        else:
            require(not reject, "expected rejection: " + label)
        count += 1
        print("PASS", label)
    weights, config = b"synthetic weights", b"{}"
    sha = hashlib.sha256(weights).hexdigest()
    git = hashlib.sha1(b"blob 2\0" + config).hexdigest()
    required = frozenset({"model.safetensors", "config.json"})
    meta = {"id": MODEL, "sha": REVISION, "siblings": [
        {"rfilename": "model.safetensors", "size": len(weights),
         "lfs": {"sha256": sha, "size": len(weights)}},
        {"rfilename": "config.json", "size": len(config), "blobId": git}]}
    def parse(m):
        return parse_metadata(m, required=required, weight_sha=sha, weight_bytes=len(weights))
    check("metadata correct", lambda: parse(meta))
    check("wrong revision", lambda: parse(dict(meta, sha="0" * 40)), True)
    check("wrong repository", lambda: parse(dict(meta, id="other")), True)
    check("missing configuration", lambda: parse(dict(meta, siblings=meta["siblings"][:1])), True)
    check("duplicate record", lambda: parse(dict(meta, siblings=meta["siblings"] * 2)), True)
    check("unexpected traversal", lambda: parse(dict(meta, siblings=meta["siblings"] + [{"rfilename": "../x"}])), True)
    check("incorrect independently pinned weight", lambda: parse_metadata(meta, required=required), True)
    with tempfile.TemporaryDirectory() as tmp:
        root = Path(tmp)
        (root / "model.safetensors").write_bytes(weights)
        (root / "config.json").write_bytes(config)
        records = parse(meta)
        check("local files correct", lambda: verify_directory(root, records, required))
        (root / "model.safetensors").write_bytes(b"x" * len(weights))
        check("same-size corrupt weights", lambda: verify_directory(root, records, required), True)
        (root / "model.safetensors").write_bytes(weights)
        (root / "config.json").write_bytes(b"[]")
        check("corrupt config", lambda: verify_directory(root, records, required), True)
        (root / "config.json").unlink()
        check("missing file", lambda: verify_directory(root, records, required), True)
        (root / "config.json").write_bytes(config)
        (root / "extra.safetensors").write_bytes(b"x")
        check("unverified extra weights", lambda: verify_directory(root, records, required), True)
        (root / "extra.safetensors").unlink()
        (root / "config.json").unlink()
        (root / "config.json").symlink_to(root / "model.safetensors")
        check("symlink rejection", lambda: verify_directory(root, records, required), True)
    print(f"PASS {count}/{count} synthetic checks; no network or real model inference")


def main():
    p = argparse.ArgumentParser(description=__doc__)
    mode = p.add_mutually_exclusive_group(required=True)
    mode.add_argument("--self-test", action="store_true")
    mode.add_argument("--verify", type=Path, metavar="MODEL_DIRECTORY",
                      help="explicitly read fixed-revision public metadata and check local bytes")
    args = p.parse_args()
    if args.self_test:
        self_test()
    else:
        records = parse_metadata(fetch_metadata())
        n = verify_directory(args.verify, records)
        print(f"PASS {n} files match pinned remote metadata; runtime compatibility NOT verified")


if __name__ == "__main__":
    main()
