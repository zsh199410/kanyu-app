#!/usr/bin/env bash
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
NATIVE="$(cd "$HERE/.." && pwd)"
SOURCE="$(cd "$1" && pwd)"
WORK="$2"
PIN=74d4f5b041ad837153b0e90fc864b8290e01d8d5
test "$(git -C "$SOURCE" rev-parse HEAD)" = "$PIN"
test -z "$(git -C "$SOURCE" status --porcelain --untracked-files=no)"
mkdir -p "$WORK" "$HERE/Generated" "$WORK/headers"
cp "$NATIVE/xl_gguf.h" "$WORK/headers/"
cp "$HERE/xl_apple_metrics.h" "$WORK/headers/"
cat > "$WORK/headers/module.modulemap" <<'EOF'
module XLNativeGGUF {
    header "xl_gguf.h"
    header "xl_apple_metrics.h"
    export *
}
EOF
for sdk in iphoneos iphonesimulator; do
  if [ "$sdk" = iphoneos ]; then arch=arm64; else arch="$(uname -m)"; fi
  case "$arch" in arm64|x86_64) ;; *) exit 2;; esac
  out="$WORK/$sdk"
  cmake -S "$NATIVE" -B "$out" -G Xcode \
    -DLLAMA_SOURCE_DIR="$SOURCE" \
    -DCMAKE_SYSTEM_NAME=iOS -DIOS=ON \
    -DCMAKE_OSX_SYSROOT="$sdk" -DCMAKE_OSX_ARCHITECTURES="$arch" \
    -DCMAKE_OSX_DEPLOYMENT_TARGET=17.0 \
    -DCMAKE_TRY_COMPILE_TARGET_TYPE=STATIC_LIBRARY \
    -DCMAKE_XCODE_ATTRIBUTE_CODE_SIGNING_ALLOWED=NO \
    -DCMAKE_XCODE_ATTRIBUTE_SUPPORTED_PLATFORMS="$sdk" \
    -DGGML_METAL=OFF -DGGML_BLAS=OFF -DGGML_ACCELERATE=OFF \
    -DGGML_OPENMP=OFF -DGGML_NATIVE=OFF
  cmake --build "$out" --config Release --target xl_gguf --parallel 2
  libs=()
  for name in xl_gguf llama ggml ggml-base ggml-cpu; do
    found="$(find "$out" -type f -name "lib$name.a" -path '*/Release*/*')"
    if [ -z "$found" ]; then found="$(find "$out" -type f -name "lib$name.a")"; fi
    test "$(printf '%s\n' "$found" | wc -l | tr -d ' ')" = 1
    test -f "$found"
    libs+=("$found")
  done
  # Darwin process metrics are compiled for the same SDK/architecture, not mocked.
  if [ "$sdk" = iphoneos ]; then target=arm64-apple-ios17.0; else target="$arch-apple-ios17.0-simulator"; fi
  xcrun --sdk "$sdk" clang++ -target "$target" -isysroot "$(xcrun --sdk "$sdk" --show-sdk-path)" \
    -std=c++17 -O2 -c "$HERE/xl_apple_metrics.cpp" -o "$out/xl_metrics.o"
  xcrun libtool -static -o "$out/libXLNativeGGUF.a" "${libs[@]}" "$out/xl_metrics.o"
  xcrun lipo -info "$out/libXLNativeGGUF.a"
  shasum -a 256 "$out/libXLNativeGGUF.a"
done
rm -rf "$HERE/Generated/XLNativeGGUF.xcframework"
xcodebuild -create-xcframework \
  -library "$WORK/iphoneos/libXLNativeGGUF.a" -headers "$WORK/headers" \
  -library "$WORK/iphonesimulator/libXLNativeGGUF.a" -headers "$WORK/headers" \
  -output "$HERE/Generated/XLNativeGGUF.xcframework"
find "$HERE/Generated/XLNativeGGUF.xcframework" -type f -name '*.a' -exec shasum -a 256 {} \;
