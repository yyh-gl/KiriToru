#!/usr/bin/env bash
# Builds build/KiriToru.app (ad-hoc signed). Usage: scripts/build.sh
source "$(dirname "${BASH_SOURCE[0]}")/env.sh"

build_core release
OUT="$BUILD/release"
APP="$ROOT/build/KiriToru.app"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

swiftc -target "$TARGET" -swift-version 5 -O -module-cache-path "$MODULE_CACHE" \
  -module-name KiriToru -I "$OUT" -L "$OUT" -lKiriToruCore \
  -o "$APP/Contents/MacOS/KiriToru" "$ROOT"/Sources/KiriToru/*.swift

cp "$ROOT/Resources/Info.plist" "$APP/Contents/Info.plist"
cp "$ROOT/Resources/AppIcon.icns" "$APP/Contents/Resources/"
cp "$ROOT/Resources/MenuBarIcon.png" "$APP/Contents/Resources/"
cp "$ROOT/Resources/MenuBarIcon@2x.png" "$APP/Contents/Resources/"

# An ad-hoc signature ("-") ties the macOS screen-recording permission to this exact binary, so every rebuild
# loses it. Signing with a persistent certificate (see README.md) keeps the permission across rebuilds.
codesign --force --sign "${KIRITORU_SIGN_IDENTITY:--}" --identifier app.kiritoru.KiriToru "$APP"

echo "Built $APP"
