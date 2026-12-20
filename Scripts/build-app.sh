#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
VENDOR="$ROOT/Vendor/Pikafish"
APP="$ROOT/dist/弈.app"
PROJECT="$ROOT/Yi.xcodeproj"
SCHEME="Yi"
BUILD_DIR="$ROOT/.build/xcode"
BUILT_APP="$BUILD_DIR/Build/Products/Release/Yi.app"
ICON="$ROOT/Resources/AppIcon.icns"

"$ROOT/Scripts/fetch-engine.sh"

for file in \
    "$VENDOR/pikafish" \
    "$VENDOR/pikafish.nnue" \
    "$VENDOR/LICENSE" \
    "$VENDOR/SHA256SUMS" \
    "$ICON"; do
    if [[ ! -s "$file" ]]; then
        echo "Missing required file: $file" >&2
        exit 1
    fi
done

xcodebuild \
    -project "$PROJECT" \
    -scheme "$SCHEME" \
    -configuration Release \
    -derivedDataPath "$BUILD_DIR" \
    build

if [[ ! -d "$BUILT_APP" ]]; then
    echo "Release app not found at $BUILT_APP" >&2
    exit 1
fi

rm -rf "$APP"
mkdir -p "$ROOT/dist"
cp -R "$BUILT_APP" "$APP"

for file in \
    "$APP/Contents/MacOS/Yi" \
    "$APP/Contents/Info.plist" \
    "$APP/Contents/Resources/AppIcon.icns" \
    "$APP/Contents/Resources/move.wav" \
    "$APP/Contents/Resources/capture.wav" \
    "$APP/Contents/Resources/check.wav" \
    "$APP/Contents/Resources/in-check.wav" \
    "$APP/Contents/Resources/Pikafish/pikafish" \
    "$APP/Contents/Resources/Pikafish/pikafish.nnue"; do
    if [[ ! -s "$file" ]]; then
        echo "Built app is missing required file: $file" >&2
        exit 1
    fi
done

plutil -lint "$APP/Contents/Info.plist" >/dev/null

codesign --force --sign - "$APP/Contents/Resources/Pikafish/pikafish" >/dev/null
codesign --force --deep --sign - "$APP" >/dev/null

echo "Built $APP"
