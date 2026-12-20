#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
DEST="$ROOT/Vendor/Pikafish"
SRC="$ROOT/.build/pikafish-src"
TAG="Pikafish-2026-09-06"
NET_VERSION="${TAG#Pikafish-}"
COMMIT="4c17cee11f888ae1d48a9494f2e2239f019f0a1f"
NET_SHA="7d13d73569a9b571ba0eb20cf1596247bc2a42738967e61afef6482b231e900e"
RELEASE_ARCHIVE="$ROOT/.build/Pikafish.$NET_VERSION.7z"
RELEASE_DIR="$ROOT/.build/pikafish-release"
RELEASE_URL="https://github.com/official-pikafish/Pikafish/releases/download/$TAG/Pikafish.$NET_VERSION.7z"

if [[ -x "$DEST/pikafish" && -s "$DEST/pikafish.nnue" ]]; then
    echo "Pikafish already present in $DEST"
    exit 0
fi

mkdir -p "$DEST"

if [[ ! -d "$SRC/.git" ]]; then
    rm -rf "$SRC"
    git clone --depth 1 --branch "$TAG" \
        https://github.com/official-pikafish/Pikafish.git "$SRC"
fi

HEAD="$(git -C "$SRC" rev-parse HEAD)"
if [[ "$HEAD" != "$COMMIT" ]]; then
    echo "Pikafish commit mismatch: expected $COMMIT, got $HEAD" >&2
    exit 1
fi

download_release_archive() {
    mkdir -p "$RELEASE_DIR"
    if [[ -s "$RELEASE_ARCHIVE" ]]; then
        return
    fi

    local tmp="$RELEASE_ARCHIVE.part"
    rm -f "$tmp"
    curl -fL --retry 3 --max-time 300 -o "$tmp" "$RELEASE_URL"
    mv "$tmp" "$RELEASE_ARCHIVE"
}

NET_PATH="$SRC/src/pikafish.nnue"
ensure_matching_net() {
    if [[ -s "$NET_PATH" ]] && \
       [[ "$(shasum -a 256 "$NET_PATH" | awk '{print $1}')" == "$NET_SHA" ]]; then
        return
    fi

    download_release_archive
    bsdtar -xf "$RELEASE_ARCHIVE" -C "$RELEASE_DIR" pikafish.nnue NNUE-License.md
    cp "$RELEASE_DIR/pikafish.nnue" "$NET_PATH"

    if [[ "$(shasum -a 256 "$NET_PATH" | awk '{print $1}')" != "$NET_SHA" ]]; then
        echo "Pikafish NNUE checksum mismatch" >&2
        exit 1
    fi
}

ensure_matching_net

if [[ ! -s "$RELEASE_DIR/NNUE-License.md" ]]; then
    download_release_archive
    bsdtar -xf "$RELEASE_ARCHIVE" -C "$RELEASE_DIR" NNUE-License.md
fi

cd "$SRC/src"
make -j4 profile-build ARCH=apple-silicon

cd "$ROOT"
cp "$SRC/src/pikafish" "$DEST/pikafish"
cp "$SRC/src/pikafish.nnue" "$DEST/pikafish.nnue"
cp "$SRC/Copying.txt" "$DEST/LICENSE"
cp "$RELEASE_DIR/NNUE-License.md" "$DEST/NNUE-License.md"
chmod +x "$DEST/pikafish"

(
    cd "$DEST"
    shasum -a 256 pikafish pikafish.nnue > SHA256SUMS
)

if [[ ! -x "$DEST/pikafish" || ! -s "$DEST/pikafish.nnue" ]]; then
    echo "Pikafish build did not produce the expected files" >&2
    exit 1
fi

echo "Pikafish built at $DEST"
