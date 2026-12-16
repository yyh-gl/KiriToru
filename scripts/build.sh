#!/usr/bin/env bash
# Builds build/ShotKit.app (ad-hoc signed). Usage: scripts/build.sh
source "$(dirname "${BASH_SOURCE[0]}")/env.sh"

build_core release
OUT="$BUILD/release"
APP="$ROOT/build/ShotKit.app"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

swiftc -target "$TARGET" -swift-version 5 -O -module-cache-path "$MODULE_CACHE" \
  -module-name ShotKit -I "$OUT" -L "$OUT" -lShotKitCore \
  -o "$APP/Contents/MacOS/ShotKit" "$ROOT"/Sources/ShotKit/*.swift

cp "$ROOT/Resources/Info.plist" "$APP/Contents/Info.plist"

# A stable identifier keeps the screen-recording permission attached across rebuilds as far as ad-hoc signing allows.
codesign --force --sign - --identifier app.shotkit.ShotKit "$APP"

echo "Built $APP"
