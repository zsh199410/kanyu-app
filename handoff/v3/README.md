# Kanyu V3 — Handoff Materials

**Repo:** `zsh199410/kanyu-app` (public)
**Branch:** `gpt/v3-handoff-materials-20261129`
**Parts HEAD:** `51a758360ececb4ec252e292c0dd451d98f72f6b` (part 14 commit, 2026-11-29 19:37 CST)
**Parts directory:** [`handoff/v3/parts/`](parts/)

## What this is

The complete Kanyu V3 working package, split into **14 independent ZIP files**
(all 565 files preserved). Each part is a standalone ZIP — **not** a `.z01`
multi-volume split — and can be unzipped on its own. The original ZIPs were
uploaded **unmodified**: size, SHA-256, ZIP CRC and inner file counts were
verified twice (against the local originals before upload, and again from
fresh downloads off GitHub after upload). See `upload_manifest.json` and
`checkpoint.json` for the numbers.

| Part | Contents | Bytes | Files |
| --- | --- | --- | --- |
| 01 `Kanyu_V3_01_Start_and_Locked_Refs.zip` | Start + locked references | 19,029,366 | 22 |
| 02 `Kanyu_V3_02_Start_and_Locked_Refs.zip` | Start + locked references | 360,736 | 15 |
| 03 `Kanyu_V3_03_Supporting_Refs.zip` | Supporting references | 15,013,759 | 11 |
| 04 `Kanyu_V3_04_Existing_Art.zip` | Existing art | 16,263,770 | 16 |
| 05 `Kanyu_V3_05_Existing_Art.zip` | Existing art | 19,081,680 | 14 |
| 06 `Kanyu_V3_06_Existing_Art.zip` | Existing art | 16,859,596 | 15 |
| 07 `Kanyu_V3_07_Existing_Art.zip` | Existing art | 19,057,725 | 16 |
| 08 `Kanyu_V3_08_New_Art_and_Icons.zip` | New art and icons | 18,860,960 | 22 |
| 09 `Kanyu_V3_09_New_Art_and_Icons.zip` | New art and icons | 18,771,316 | 144 |
| 10 `Kanyu_V3_10_New_Art_and_Icons.zip` | New art and icons | 12,377,073 | 14 |
| 11 `Kanyu_V3_11_Redraw_Art.zip` | Redraw art | 9,296,417 | 15 |
| 12 `Kanyu_V3_12_Xcode_Assets.zip` | Xcode assets | 18,041,773 | 45 |
| 13 `Kanyu_V3_13_Xcode_Assets.zip` | Xcode assets | 18,490,962 | 172 |
| 14 `Kanyu_V3_14_Xcode_Assets.zip` | Xcode assets | 17,558,247 | 44 |
| **Total** | | **219,063,380** | **565** |

SHA-256 for every part is in `upload_manifest.json` (and in the original
`Kanyu_V3_SHA256.txt` that shipped with the package).

## Contents at a glance

- `01_locked_reference` — 4 locked-version images (bazi / fengshui / home / ziwei)
- `02_supporting_reference` — 11 reference images
- `03_existing_assets` — 61 existing assets
- `07_candidate_assets` — 180 files (68 new art + 56 template PNGs + 56 SVGs)
- `09_redraw_candidates` — 15 files (6 redraw candidates, each with finished + `_raw`, plus contact sheet and `redraw_manifest.csv`)
- `10_integration` — 130 `.imageset` directories, `verify_package.py`, `compare_screens.py`, `routes.json`, `LockedCandidates.xcassets`, 3 Swift files
- `08_native_components/LockedVisualComponents.swift` — 11 structs (8 Views + LockedButtonStyle + LockedDatum, …)
- `04_asset_specs` — `asset_delivery_index.csv` / `required_asset_manifest.csv` (133 rows each), existing-asset manifest (61), new-art candidates (68), vector candidates (56), reference manifest (15), `design_tokens.json`
- `05_route_specs/route_inventory.csv` — 186 rows, 186 unique route IDs
- `06_qa` — `candidate_art_generation.py`, `candidate_icon_generation.py`, `package_sha256.txt` (564 lines), `baseline.json`
- `11_handoff` — `START_HERE.md`, `checkpoint.json`, `asset_approval.csv`, `route_acceptance.csv`, `package_verification.txt`
- Root docs: `Execution_Guide.md` / `.docx`, `V3_Execution_Addendum.md`, `V2_Asset_Notes.md`, `README.txt`

Package self-check (from the original README):
`PASS: 15 reference hashes, 61 existing PNGs, 68 art PNGs, 56 SVGs, 6 redraw candidates, 130 catalog entries, 186 unique routes.`

## Important — read before building anything

- **VISUAL APPROVAL NOT TESTED.** The candidate art in this package has **not**
  passed final visual approval. This delivery is packaging only — **no IPA is
  built from it**.
- Do **not** start importing art until all 14 parts are present and verified.
  Verify first, then restore, then work from the restored tree.
- This branch touches **nothing** else: no `main`, no other development branch
  or PR, no app source, algorithm, test or golden file, no locked visual, no
  merge, no Release, no signing.

## Restore (Codex / GPT)

See [`DOWNLOAD_GUIDE.md`](DOWNLOAD_GUIDE.md) for download options.

```sh
# 1. Put all 14 ZIPs in one directory, e.g. ./parts
# 2. Verify + restore (stdlib only, safe to re-run):
python3 restore_v3.py --parts-dir ./parts --out-dir ./Kanyu_V3

# Verify only, without extracting:
python3 restore_v3.py --parts-dir ./parts --verify-only
```

`restore_v3.py` checks size + SHA-256 + ZIP CRC + inner file count against
`upload_manifest.json`, extracts everything into **one** `Kanyu_V3` directory,
skips files that already exist with identical content, and **never overwrites**
a file whose content differs (it reports it as a conflict instead).

## After restoring

1. Read `Kanyu_V3/11_handoff/START_HERE.md`, then `Kanyu_V3/Execution_Guide.md`.
2. Re-verify inside the restored tree:
   ```sh
   cd Kanyu_V3
   shasum -a 256 -c 06_qa/package_sha256.txt
   python3 10_integration/verify_package.py   # needs Pillow; use a venv if missing
   ```

## Files in this directory

- `README.md` — this file
- `DOWNLOAD_GUIDE.md` — how to download the 14 parts (web UI, git clone, raw URLs)
- `restore_v3.py` — verify + restore script (Python 3 stdlib only)
- `upload_manifest.json` — machine-readable manifest (sizes, SHA-256, file counts)
- `checkpoint.json` — upload + verification status record
- `parts/` — the 14 original ZIPs
