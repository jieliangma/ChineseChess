#!/bin/bash
# One-command setup: fetch Pikafish and build the app.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

"$ROOT/Scripts/fetch-engine.sh"
"$ROOT/Scripts/build-app.sh"

echo
echo "完成：open \"$ROOT/dist/弈.app\""
