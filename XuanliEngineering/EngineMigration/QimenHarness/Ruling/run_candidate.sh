#!/bin/bash
set -euo pipefail
E="$GITHUB_WORKSPACE/RulingEvidence"
here="$(cd "$(dirname "$0")" && pwd)"
git fetch --depth=1 origin a955397bda982ea6d9bbb5a74d8e63fba73500d3
python3 "$here/prepare_candidate.py" "$RUNNER_TEMP/xl26-candidate" | tee "$E/candidate-integrity.log"
device=$(python3 -c 'import json,sys; d=json.load(open(sys.argv[1]))["devices"]; print(next(x["udid"] for k in sorted(d,reverse=True) if "iOS" in k for x in d[k] if x.get("isAvailable") and x["name"].startswith("iPhone")))' "$E/devices.json")
cd "$RUNNER_TEMP/xl26-candidate"
xcodegen generate
set +e
xcodebuild -project XLQimenHarness.xcodeproj -scheme XLQimenHarness -destination "platform=iOS Simulator,id=$device" -derivedDataPath "$RUNNER_TEMP/xl26-new" -resultBundlePath "$E/candidate.xcresult" -parallel-testing-enabled NO CODE_SIGNING_ALLOWED=NO test 2>&1 | tee "$E/candidate-test.log"
rc=${PIPESTATUS[0]}
set -e
python3 "$here/extract_evidence.py" "$E" "$rc"
test "$rc" = 0
