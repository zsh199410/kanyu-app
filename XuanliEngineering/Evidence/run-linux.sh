#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
swiftc --version
git hash-object Sources/AIContracts.swift
swiftc Sources/AIContracts.swift Evidence/round15/main.swift -o "$tmp/check15"
"$tmp/check15"
git hash-object Sources/XLRangeContract.swift
swiftc Sources/XLRangeContract.swift Evidence/round16/main.swift -o "$tmp/check16"
"$tmp/check16"
git hash-object Sources/XLDataStore.swift Evidence/round17/data_test.swift
swiftc Sources/AIContracts.swift Sources/XLDataStore.swift Evidence/round17/data_test.swift -o "$tmp/check17"
"$tmp/check17"
