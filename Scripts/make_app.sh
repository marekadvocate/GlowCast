#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="$ROOT/build/GlowCast.app"

# Newer Command Line Tools ship a macOS 27+ SDK whose SwiftUI needs a macro plugin
# that only full Xcode includes. Without it, build against the newest older SDK.
DEV="$(xcode-select -p)"
if [ -z "${SDKROOT:-}" ] && [[ "$DEV" == *CommandLineTools* ]] \
    && [ ! -e "$DEV/usr/lib/swift/host/plugins/libSwiftUIMacros.dylib" ]; then
    SDK="$(ls -d "$DEV"/SDKs/MacOSX*.*.sdk 2>/dev/null \
        | awk -F'MacOSX' '{ if ($NF + 0 < 27) print }' | sort -V | tail -1)"
    if [ -n "$SDK" ]; then
        export SDKROOT="$SDK"
        echo "==> using $(basename "$SDK") (no SwiftUI macro plugin in Command Line Tools)"
    fi
fi

echo "==> building release"
swift build -c release --package-path "$ROOT"
BIN="$ROOT/.build/release/GlowCast"

echo "==> assembling $APP"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/GlowCast"
cp "$ROOT/Scripts/Info.plist" "$APP/Contents/Info.plist"
cp "$ROOT/Scripts/AppIcon.icns" "$APP/Contents/Resources/AppIcon.icns"

echo "==> signing"
# Prefer the stable self-signed identity so macOS TCC grants (Input Monitoring)
# persist across rebuilds; fall back to ad-hoc for anyone without that cert.
if security find-certificate -c "GlowCast Self Signed" >/dev/null 2>&1; then
    codesign --force --deep --sign "GlowCast Self Signed" "$APP"
else
    codesign --force --deep --sign - "$APP"
fi

echo "==> done: $APP"
