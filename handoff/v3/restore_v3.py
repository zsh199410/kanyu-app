#!/usr/bin/env python3
"""Restore the Kanyu V3 split package from the 14 original ZIP parts.

Usage:
    python3 restore_v3.py [--parts-dir DIR] [--out-dir DIR]
                           [--manifest FILE] [--verify-only]

- Verifies every part against upload_manifest.json (size, SHA-256, ZIP CRC,
  inner file count) before extracting anything.
- Extracts all 14 parts into ONE directory (default ./Kanyu_V3).
  The parts are independent ZIPs, not a .z01 multi-volume split.
- Safe to run repeatedly: files that already exist with identical content
  are skipped; files that exist with DIFFERENT content are reported as
  conflicts and are never overwritten.
- Rejects unsafe ZIP entries (absolute paths, ".." traversal).

Exit codes: 0 = verified / restored OK; 1 = usage error; 2 = verification
or restore failure (see the printed error report).
Requires only the Python 3 standard library (3.8+). No Pillow needed.
"""

import argparse
import hashlib
import json
import os
import shutil
import sys
import time
import zipfile
from pathlib import Path, PurePosixPath

CHUNK = 1024 * 1024


def sha256_of_file(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        while True:
            chunk = f.read(CHUNK)
            if not chunk:
                break
            h.update(chunk)
    return h.hexdigest()


def sha256_of_zip_member(zf, info):
    h = hashlib.sha256()
    with zf.open(info, "r") as f:
        while True:
            chunk = f.read(CHUNK)
            if not chunk:
                break
            h.update(chunk)
    return h.hexdigest()


def safe_target(out_dir, member_name):
    """Map a ZIP member name to a path under out_dir, or return None if unsafe."""
    posix = PurePosixPath(member_name)
    if posix.is_absolute() or posix.drive:
        return None
    parts = [p for p in posix.parts if p not in ("", ".")]
    if not parts or ".." in parts:
        return None
    return out_dir.joinpath(*parts)


def load_manifest(manifest_path):
    with open(manifest_path, "r", encoding="utf-8") as f:
        data = json.load(f)
    if "parts" not in data or not isinstance(data["parts"], list):
        raise ValueError("manifest has no 'parts' list")
    return data


def verify_parts(parts_dir, manifest):
    """Return (report_lines, errors, verified_zips)."""
    lines = []
    errors = []
    verified = {}
    for part in manifest["parts"]:
        name = part["filename"]
        path = parts_dir / name
        if not path.is_file():
            errors.append(f"{name}: MISSING in {parts_dir}")
            lines.append(f"{name}: MISSING")
            continue
        size = path.stat().st_size
        if size != part["bytes"]:
            errors.append(f"{name}: size {size} != manifest {part['bytes']}")
            lines.append(f"{name}: SIZE MISMATCH ({size} != {part['bytes']})")
            continue
        digest = sha256_of_file(path)
        if digest != part["sha256"]:
            errors.append(f"{name}: sha256 {digest} != manifest {part['sha256']}")
            lines.append(f"{name}: SHA256 MISMATCH")
            continue
        try:
            with zipfile.ZipFile(path) as zf:
                bad = zf.testzip()
                inner = len(zf.namelist())
        except zipfile.BadZipFile as exc:
            errors.append(f"{name}: not a valid ZIP ({exc})")
            lines.append(f"{name}: BAD ZIP")
            continue
        if bad is not None:
            errors.append(f"{name}: CRC failure in member {bad}")
            lines.append(f"{name}: CRC FAILED ({bad})")
            continue
        if inner != part["inner_files"]:
            errors.append(
                f"{name}: inner files {inner} != manifest {part['inner_files']}"
            )
            lines.append(f"{name}: INNER COUNT MISMATCH ({inner} != {part['inner_files']})")
            continue
        verified[name] = path
        lines.append(f"{name}: OK ({size} bytes, {inner} files)")
    return lines, errors, verified


def restore(parts_dir, out_dir, manifest, verify_only=False):
    lines, errors, verified = verify_parts(parts_dir, manifest)
    print("== verify parts ==")
    for line in lines:
        print("  " + line)
    if errors:
        print(f"\nVERIFICATION FAILED: {len(errors)} error(s)")
        for err in errors:
            print("  ! " + err)
        return 2
    print(f"\nAll {len(verified)}/14 parts verified (size + SHA-256 + CRC + file count).")
    if verify_only:
        return 0

    out_dir.mkdir(parents=True, exist_ok=True)
    extracted = 0
    skipped = 0
    conflicts = []
    members_total = 0
    for part in manifest["parts"]:
        name = part["filename"]
        path = verified[name]
        with zipfile.ZipFile(path) as zf:
            for info in zf.infolist():
                members_total += 1
                target = safe_target(out_dir, info.filename)
                if target is None:
                    conflicts.append(f"{name}:{info.filename}: unsafe path, skipped")
                    continue
                if info.is_dir():
                    target.mkdir(parents=True, exist_ok=True)
                    continue
                if target.exists() and not target.is_file():
                    conflicts.append(
                        f"{name}:{info.filename}: target exists and is not a file"
                    )
                    continue
                if target.is_file():
                    if sha256_of_file(target) == sha256_of_zip_member(zf, info):
                        skipped += 1
                        continue
                    conflicts.append(
                        f"{name}:{info.filename}: target exists with DIFFERENT "
                        "content, not overwritten"
                    )
                    continue
                target.parent.mkdir(parents=True, exist_ok=True)
                with zf.open(info, "r") as src, open(target, "wb") as dst:
                    shutil.copyfileobj(src, dst, CHUNK)
                try:
                    mtime = time.mktime(info.date_time + (0, 0, -1))
                    os.utime(target, (mtime, mtime))
                except (ValueError, OverflowError, OSError):
                    pass
                extracted += 1

    print(f"\n== restore to {out_dir} ==")
    print(f"  members processed: {members_total} (manifest total: "
          f"{manifest.get('total_inner_files', '?')})")
    print(f"  files extracted:   {extracted}")
    print(f"  files skipped (already identical): {skipped}")
    if conflicts:
        print(f"  CONFLICTS: {len(conflicts)}")
        for c in conflicts:
            print("  ! " + c)
        print("\nRESTORE INCOMPLETE: resolve the conflicts above (move or "
              "remove the differing files, then re-run). Nothing was overwritten.")
        return 2
    if members_total != manifest.get("total_inner_files"):
        print("\nWARNING: member count differs from manifest total; "
              "the restore may be incomplete.")
        return 2
    print("\nRESTORE OK: Kanyu_V3 is complete. Next: read "
          "Kanyu_V3/11_handoff/START_HERE.md and Kanyu_V3/Execution_Guide.md.")
    return 0


def main(argv=None):
    here = Path(__file__).resolve().parent
    parser = argparse.ArgumentParser(
        description="Verify and restore the Kanyu V3 14-part split package."
    )
    parser.add_argument("--parts-dir", default="parts",
                        help="directory holding the 14 ZIP parts (default: parts)")
    parser.add_argument("--out-dir", default="Kanyu_V3",
                        help="directory to restore into (default: Kanyu_V3)")
    parser.add_argument("--manifest", default=str(here / "upload_manifest.json"),
                        help="path to upload_manifest.json")
    parser.add_argument("--verify-only", action="store_true",
                        help="only verify the parts, do not extract")
    args = parser.parse_args(argv)

    try:
        manifest = load_manifest(args.manifest)
    except (OSError, ValueError, json.JSONDecodeError) as exc:
        print(f"ERROR: cannot read manifest {args.manifest}: {exc}", file=sys.stderr)
        return 1
    parts_dir = Path(args.parts_dir)
    if not parts_dir.is_dir():
        print(f"ERROR: parts dir not found: {parts_dir}", file=sys.stderr)
        return 1
    return restore(parts_dir, Path(args.out_dir), manifest,
                   verify_only=args.verify_only)


if __name__ == "__main__":
    sys.exit(main())
