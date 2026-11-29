# Kanyu V3 — Download Guide

**Repo:** `zsh199410/kanyu-app` (public)
**Branch:** `gpt/v3-handoff-materials-20261129`
**Parts directory:** `handoff/v3/parts/` — 14 ZIPs, 219,063,380 bytes total (~209 MB)

Download **all 14 parts** into one directory before verifying or restoring.
Do not start importing art while parts are still missing.

## Option A — Git clone (recommended)

```sh
git clone --branch gpt/v3-handoff-materials-20261129 --single-branch --depth 1 \
  https://github.com/zsh199410/kanyu-app.git kanyu-v3
cd kanyu-v3/handoff/v3
python3 restore_v3.py --parts-dir ./parts --out-dir ./Kanyu_V3
```

Notes:

- `--depth 1` keeps the clone small; the branch history is only the handoff
  commits, so a full clone is also fine.
- No GitHub token is needed — the repo is public.

## Option B — Raw file URLs

Base URL:
`https://raw.githubusercontent.com/zsh199410/kanyu-app/gpt/v3-handoff-materials-20261129/handoff/v3/parts/`

```sh
mkdir -p parts && cd parts
BASE="https://raw.githubusercontent.com/zsh199410/kanyu-app/gpt/v3-handoff-materials-20261129/handoff/v3/parts"
for f in \
  Kanyu_V3_01_Start_and_Locked_Refs.zip \
  Kanyu_V3_02_Start_and_Locked_Refs.zip \
  Kanyu_V3_03_Supporting_Refs.zip \
  Kanyu_V3_04_Existing_Art.zip \
  Kanyu_V3_05_Existing_Art.zip \
  Kanyu_V3_06_Existing_Art.zip \
  Kanyu_V3_07_Existing_Art.zip \
  Kanyu_V3_08_New_Art_and_Icons.zip \
  Kanyu_V3_09_New_Art_and_Icons.zip \
  Kanyu_V3_10_New_Art_and_Icons.zip \
  Kanyu_V3_11_Redraw_Art.zip \
  Kanyu_V3_12_Xcode_Assets.zip \
  Kanyu_V3_13_Xcode_Assets.zip \
  Kanyu_V3_14_Xcode_Assets.zip ; do
  curl -fSL -o "$f" "$BASE/$f" || exit 1
done
```

## Option C — GitHub web UI

Open <https://github.com/zsh199410/kanyu-app/tree/gpt/v3-handoff-materials-20261129/handoff/v3/parts>,
open each of the 14 ZIPs and use **Download** (or **Raw**). Move all 14 into
one directory. This is the slowest option; prefer A or B.

## Verify after downloading

```sh
# From handoff/v3 (this directory), with the 14 ZIPs in ./parts:
python3 restore_v3.py --parts-dir ./parts --verify-only
```

Expected result: `All 14/14 parts verified (size + SHA-256 + CRC + file count).`
If any part fails, re-download that one part only (same filename) and verify
again. SHA-256 values are listed in `upload_manifest.json`.

## Restore

```sh
python3 restore_v3.py --parts-dir ./parts --out-dir ./Kanyu_V3
```

Then read `Kanyu_V3/11_handoff/START_HERE.md` and `Kanyu_V3/Execution_Guide.md`.
