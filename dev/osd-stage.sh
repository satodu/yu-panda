#!/usr/bin/env bash
# Assemble the OSD design as it installs: its own folder, with the look, the two
# drawing parts and the styles it shares with the top bar copied into shared/. A
# store design may only import inside its folder.
# Usage: dev/osd-stage.sh <id> <out-dir>
set -euo pipefail
id="$1" out="$2"
here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
bar="$here/barstyles/yu-bar"
cp -r "$here/osds/$id/." "$out/"
shared="$out/shared"
mkdir -p "$shared/parts" "$shared/lib" "$shared/styles"
cp "$bar/Look.qml" "$shared/"
cp "$bar/parts/Plate.qml" "$bar/parts/Mark.qml" "$bar/parts/Icon.qml" "$bar/parts/Title.qml" "$shared/parts/"
cp "$bar/lib/draw.js" "$bar/lib/strings.js" "$shared/lib/"
cp "$here"/styles/*.qml "$here"/styles/*.js "$here/styles/qmldir" "$shared/styles/"
for style in "$here"/styles/*/Style.qml; do
  name="$(basename "$(dirname "$style")")"
  mkdir -p "$shared/styles/$name"
  cp "$style" "$shared/styles/$name/"
done
# the design plays nothing: the sound source stays out of its copy
python3 "$here/dev/readonly-style.py" "$shared/styles/YuStyle.qml"
rm "$shared/styles/MediaSource.qml"
sed -i '/MediaSource/d' "$shared/styles/qmldir"
cp "$here/LICENSE" "$out/LICENSE"
