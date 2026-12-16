#!/usr/bin/env bash
# SwiftPM (`swift build`/`swift test`) fails inside the Claude Code sandbox because it writes
# temporary files under /var/folders, so these scripts call swiftc directly.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUILD="$ROOT/.build/scripts"
DEV="/Library/Developer/CommandLineTools/Library/Developer"
if [[ -d "/Applications/Xcode.app" ]]; then
  DEV="$(xcode-select -p)/Platforms/MacOSX.platform/Developer"
fi
FRAMEWORKS="$DEV/Frameworks"
DEV_LIB="$DEV/usr/lib"
TOOLCHAIN_DIR="$(dirname "$(dirname "$(xcrun --find swiftc 2>/dev/null)")")"
TESTING_PLUGINS="$TOOLCHAIN_DIR/lib/swift/host/plugins/testing"
MODULE_CACHE="$BUILD/module-cache"
TARGET="arm64-apple-macosx14.0"

export CLANG_MODULE_CACHE_PATH="$MODULE_CACHE"
mkdir -p "$BUILD" "$MODULE_CACHE"

SWIFTC=(swiftc -target "$TARGET" -swift-version 6 -module-cache-path "$MODULE_CACHE")

build_core() {
  local mode="$1"
  local out="$BUILD/$mode"
  mkdir -p "$out"
  local flags=(-Onone -g -enable-testing)
  if [[ "$mode" == "release" ]]; then
    flags=(-O)
  fi
  "${SWIFTC[@]}" "${flags[@]}" -parse-as-library -module-name ShotKitCore \
    -emit-library -static -emit-module -emit-module-path "$out/ShotKitCore.swiftmodule" \
    -o "$out/libShotKitCore.a" "$ROOT"/Sources/ShotKitCore/*.swift
}
