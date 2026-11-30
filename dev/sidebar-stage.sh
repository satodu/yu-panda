#!/usr/bin/env bash
# Assemble the Super+Escape design as it installs: its own folder, with the top
# bar's parts and styles copied into shared/. A store design may only import
# inside its folder, and never opens a window of its own.
# Usage: dev/sidebar-stage.sh <id> <out-dir>
set -euo pipefail
id="$1" out="$2"
here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cp -r "$here/sidebars/$id/." "$out/"
cp -rL "$here/barstyles/yu-bar" "$out/shared"
rm -f "$out/shared/Scene.qml" "$out/shared/README.md" "$out/shared/manifest.json"
# nor the phone reader: the menu has no phone
rm -rf "$out/shared/assets" "$out/shared/bin"
cp "$here/LICENSE" "$out/LICENSE"
