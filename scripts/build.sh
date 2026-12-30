#!/usr/bin/env bash
# Builds build/Owlmighty.app (ad-hoc signed). Usage: scripts/build.sh
source "$(dirname "${BASH_SOURCE[0]}")/env.sh"

build_core release
OUT="$BUILD/release"
APP="$ROOT/build/Owlmighty.app"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

swiftc -target "$TARGET" -swift-version 5 -O -module-cache-path "$MODULE_CACHE" \
  -module-name Owlmighty -I "$OUT" -L "$OUT" -lOwlmightyCore \
  -o "$APP/Contents/MacOS/Owlmighty" "$ROOT"/Sources/Owlmighty/*.swift

cp "$ROOT/Resources/Info.plist" "$APP/Contents/Info.plist"
cp "$ROOT/Resources/AppIcon.icns" "$APP/Contents/Resources/"
cp "$ROOT/Resources/MenuBarIcon.png" "$APP/Contents/Resources/"
cp "$ROOT/Resources/MenuBarIcon@2x.png" "$APP/Contents/Resources/"

# An ad-hoc signature ("-") ties the macOS screen-recording permission to this exact binary, so every rebuild
# loses it. Signing with a persistent certificate (see README.md) keeps the permission across rebuilds.
codesign --force --sign "${OWLMIGHTY_SIGN_IDENTITY:--}" --identifier app.owlmighty.Owlmighty "$APP"

echo "Built $APP"
