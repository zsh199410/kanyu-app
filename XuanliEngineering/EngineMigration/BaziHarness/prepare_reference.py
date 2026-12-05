#!/usr/bin/env python3
"""Verify frozen source objects and generate an independent reference module.
No edits to original sources; fail before build on drift.
"""
from pathlib import Path
import hashlib, shutil
here = Path(__file__).resolve().parent
root = here.parents[2]
# .../repo/XuanliEngineering/EngineMigration/BaziHarness
expected = {
    "Sources/BaziModule.swift": "6804194d1efd7f5e0f2fce8f8da9f77740434489",
    "Sources/DesignSystemV2.swift": "caa40f345ead8f8427e1d83a3cbef1ae47e78e02",
    "Sources/TrueSolarTime.swift": "960032b8ed25f29ea21a51f363831e6f70446a29",
    "Tests/GoldenChartsTests.swift": "6871170b9480f991949d7da1969aa6e61b8af61d",
    "Tests/golden_charts.json": "f96acd9953b780a8e0bf8964d44468f418362c0c",
    "project.yml": "9334328c59aefe55f62752c5ad9bac7a7f41e7c2",
}
def blob(data):
    return hashlib.sha1(b"blob "+str(len(data)).encode()+b"\0"+data).hexdigest()
for p, h in expected.items():
    actual = blob((root/p).read_bytes())
    if actual != h: raise SystemExit(f"FROZEN_SOURCE_DRIFT {p}: {actual} != {h}")
    print(f"FROZEN_OK {p} {h}")
original = (root/"Sources/BaziModule.swift").read_bytes()
marker = "// MARK: - 八字排盘页 v5".encode()
assert original.count(marker) == 1
core = original[:original.index(marker)]
design = (root/"Sources/DesignSystemV2.swift").read_bytes()
start = design.index(b"enum AppSettings {")
stop = design.index(b"\n}", start)+2
settings = b"import Foundation\n\n"+design[start:stop]+b"\n"
pairs = {
    "Sources/BaziCore.swift": core,
    "Sources/AppSettings.swift": settings,
    "Sources/TrueSolarTime.swift": (root/"Sources/TrueSolarTime.swift").read_bytes(),
    "Tests/GoldenChartsTests.swift": (root/"Tests/GoldenChartsTests.swift").read_bytes().replace(b"@testable import Kanyu", b"@testable import XLBaziHarness"),
    "Fixtures/golden_charts.json": (root/"Tests/golden_charts.json").read_bytes()
}
for p, expected_bytes in pairs.items():
    actual = (here/p).read_bytes()
    if actual != expected_bytes: raise SystemExit(f"MIGRATION_SOURCE_DRIFT {p}: {blob(actual)} != {blob(expected_bytes)}")
    print(f"MIGRATION_EXACT {p} {blob(actual)}")
ref = here/"GeneratedReference"
ref.mkdir(exist_ok=True)
for name, data in [("BaziCore.swift",core),("AppSettings.swift",settings),("TrueSolarTime.swift",pairs["Sources/TrueSolarTime.swift"])]:
    (ref/name).write_bytes(data)
print("Reference module generated from verified original source; no fixture changes.")
