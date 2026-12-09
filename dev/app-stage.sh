#!/usr/bin/env bash
# Copy Yu Settings into a folder as plain files, so the app can travel inside a
# store item: the repo links (styles, colour schemes, the launcher and dock
# parts) become copies. The app is not changed; app/ stays the only source.
# Usage: dev/app-stage.sh <destination-folder>
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
out="${1:?usage: dev/app-stage.sh <destination-folder>}"
rm -rf "$out"
mkdir -p "$out"
cp -rL "$here/app/." "$out/"
# the menu entry script is for a checkout of the repo, not for a copy
rm -f "$out/install-app.sh"
find "$out" -name '__pycache__' -prune -exec rm -rf {} +
