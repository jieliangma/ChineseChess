#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
VENDOR="$ROOT/Vendor/Pikafish"
APP="$ROOT/dist/弈.app"
INFO_TEMPLATE="$ROOT/Resources/Info.plist.template"
ICON="$ROOT/Resources/AppIcon.icns"

"$ROOT/Scripts/fetch-engine.sh"

for file in \
    "$VENDOR/pikafish" \
    "$VENDOR/pikafish.nnue" \
    "$VENDOR/LICENSE" \
    "$VENDOR/SHA256SUMS" \
    "$INFO_TEMPLATE" \
    "$ICON"; do
    if [[ ! -s "$file" ]]; then
        echo "Missing required file: $file" >&2
        exit 1
    fi
done

swift build -c release --package-path "$ROOT"
BIN_DIR="$(swift build -c release --package-path "$ROOT" --show-bin-path)"
BIN="$BIN_DIR/Yi"
if [[ ! -x "$BIN" ]]; then
    echo "Release executable not found at $BIN" >&2
    exit 1
fi

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources/Pikafish"

cp "$BIN" "$APP/Contents/MacOS/Yi"
chmod +x "$APP/Contents/MacOS/Yi"

cp "$VENDOR/pikafish" "$APP/Contents/Resources/Pikafish/pikafish"
chmod +x "$APP/Contents/Resources/Pikafish/pikafish"
cp "$VENDOR/pikafish.nnue" "$APP/Contents/Resources/Pikafish/pikafish.nnue"
cp "$VENDOR/LICENSE" "$APP/Contents/Resources/Pikafish/LICENSE"
cp "$VENDOR/SHA256SUMS" "$APP/Contents/Resources/Pikafish/SHA256SUMS"

if [[ -s "$VENDOR/NNUE-License.md" ]]; then
    cp "$VENDOR/NNUE-License.md" "$APP/Contents/Resources/Pikafish/NNUE-License.md"
fi
if [[ -s "$VENDOR/README.md" ]]; then
    cp "$VENDOR/README.md" "$APP/Contents/Resources/Pikafish/README.md"
fi

cp "$ICON" "$APP/Contents/Resources/AppIcon.icns"
cp "$ROOT/THIRD_PARTY_NOTICES.md" "$APP/Contents/Resources/THIRD_PARTY_NOTICES.md"
cp "$INFO_TEMPLATE" "$APP/Contents/Info.plist"
plutil -lint "$APP/Contents/Info.plist" >/dev/null

codesign --force --sign - "$APP/Contents/Resources/Pikafish/pikafish" >/dev/null
codesign --force --deep --sign - "$APP" >/dev/null

echo "Built $APP"
