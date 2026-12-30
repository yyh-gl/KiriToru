#!/usr/bin/env bash
# Usage: scripts/test.sh [--filter <pattern>]
source "$(dirname "${BASH_SOURCE[0]}")/env.sh"

build_core debug
OUT="$BUILD/debug"

RUNNER="$OUT/TestRunner.swift"
cat > "$RUNNER" <<'EOF'
import Testing
@main struct OwlmightyTestRunner {
  static func main() async { await Testing.__swiftPMEntryPoint() as Never }
}
EOF

"${SWIFTC[@]}" -Onone -g -parse-as-library -module-name OwlmightyCoreTests \
  -I "$OUT" -L "$OUT" -lOwlmightyCore \
  -F "$FRAMEWORKS" -I "$FRAMEWORKS" \
  -Xlinker -rpath -Xlinker "$FRAMEWORKS" -Xlinker -rpath -Xlinker "$DEV_LIB" \
  -plugin-path "$TESTING_PLUGINS" \
  -o "$OUT/OwlmightyCoreTests" \
  "$ROOT"/Tests/OwlmightyCoreTests/*.swift "$RUNNER"

"$OUT/OwlmightyCoreTests" "$@"
