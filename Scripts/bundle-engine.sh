#!/bin/bash
set -euo pipefail

# Copies the locally built Pikafish engine and its notices into an app bundle.
# Called from the Xcode "Bundle Pikafish" build phase, or directly with the
# destination Resources directory as the first argument.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
VENDOR="$ROOT/Vendor/Pikafish"

if [[ -n "${TARGET_BUILD_DIR:-}" && -n "${UNLOCALIZED_RESOURCES_FOLDER_PATH:-}" ]]; then
    RESOURCES_DIR="$TARGET_BUILD_DIR/$UNLOCALIZED_RESOURCES_FOLDER_PATH"
elif [[ -n "${1:-}" ]]; then
    RESOURCES_DIR="$1"
else
    echo "Usage: Scripts/bundle-engine.sh <App.app/Contents/Resources>" >&2
    exit 1
fi

REQUIRED_FILES=(
    pikafish
    pikafish.nnue
    LICENSE
    NNUE-License.md
    SHA256SUMS
)

if [[ ! -x "$VENDOR/pikafish" || ! -s "$VENDOR/pikafish.nnue" ]]; then
    echo "warning: Pikafish not built; run Scripts/fetch-engine.sh to bundle the engine" >&2
    exit 0
fi

for file in "${REQUIRED_FILES[@]}"; do
    if [[ ! -s "$VENDOR/$file" ]]; then
        echo "Missing required file: $VENDOR/$file" >&2
        exit 1
    fi
done

DEST="$RESOURCES_DIR/Pikafish"
mkdir -p "$DEST"

cp "$VENDOR/pikafish" "$DEST/pikafish"
chmod +x "$DEST/pikafish"
cp "$VENDOR/pikafish.nnue" "$DEST/pikafish.nnue"
cp "$VENDOR/LICENSE" "$DEST/LICENSE"
cp "$VENDOR/NNUE-License.md" "$DEST/NNUE-License.md"
cp "$VENDOR/SHA256SUMS" "$DEST/SHA256SUMS"
if [[ -s "$VENDOR/README.md" ]]; then
    cp "$VENDOR/README.md" "$DEST/README.md"
fi

IDENTITY="${EXPANDED_CODE_SIGN_IDENTITY:-}"
if [[ -z "$IDENTITY" ]]; then
    IDENTITY="-"
fi
codesign --force --sign "$IDENTITY" "$DEST/pikafish" >/dev/null
