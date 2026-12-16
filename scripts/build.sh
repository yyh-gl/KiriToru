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

# An ad-hoc signature ("-") ties the macOS screen-recording permission to this exact binary, so every rebuild
# loses it. Signing with a persistent certificate (see README.md) keeps the permission across rebuilds.
codesign --force --sign "${SHOTKIT_SIGN_IDENTITY:--}" --identifier app.shotkit.ShotKit "$APP"

echo "Built $APP"
