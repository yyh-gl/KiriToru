#!/usr/bin/env bash
# SwiftPM (`swift build`/`swift test`) fails inside the Claude Code sandbox because it writes
# temporary files under /var/folders, so these scripts call swiftc directly.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUILD="$ROOT/.build/scripts"
# Follow the active developer directory, the same source xcrun uses to pick the compiler below, so the
# Testing framework always matches the compiler (an Xcode that isn't selected must not be used).
DEVELOPER_DIR_SELECTED="$(xcode-select -p)"
if [[ "$DEVELOPER_DIR_SELECTED" == */CommandLineTools ]]; then
  DEV="$DEVELOPER_DIR_SELECTED/Library/Developer"
  FRAMEWORKS="$DEV/Frameworks"
else
  DEV="$DEVELOPER_DIR_SELECTED/Platforms/MacOSX.platform/Developer"
  FRAMEWORKS="$DEV/Library/Frameworks"
fi
DEV_LIB="$DEV/usr/lib"
TOOLCHAIN_DIR="$(dirname "$(dirname "$(xcrun --find swiftc 2>/dev/null)")")"
TESTING_PLUGINS="$TOOLCHAIN_DIR/lib/swift/host/plugins/testing"
MODULE_CACHE="$BUILD/module-cache"
TARGET="$(uname -m)-apple-macosx14.0"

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
  "${SWIFTC[@]}" "${flags[@]}" -parse-as-library -module-name OwlmightyCore \
    -emit-library -static -emit-module -emit-module-path "$out/OwlmightyCore.swiftmodule" \
    -o "$out/libOwlmightyCore.a" "$ROOT"/Sources/OwlmightyCore/*.swift
}
