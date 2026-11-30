#!/usr/bin/env bash
# Assemble the notification design as it installs: its own folder, the card from
# notifications/NotificationCard.qml as Face.qml, and a copy of styles/. A store
# design may only import inside its folder, so those two imports are rewritten.
# Usage: dev/notification-stage.sh <id> <out-dir>
set -euo pipefail
id="$1" out="$2"
here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cp -r "$here/notifications/$id/." "$out/"
mkdir -p "$out/styles"
cp "$here"/styles/*.qml "$here"/styles/*.js "$here/styles/qmldir" "$out/styles/"
for style in "$here"/styles/*/Style.qml; do
  name="$(basename "$(dirname "$style")")"
  mkdir -p "$out/styles/$name"
  cp "$style" "$out/styles/$name/"
done
# the card plays nothing: the sound source stays out of its copy
python3 "$here/dev/readonly-style.py" "$out/styles/YuStyle.qml"
rm "$out/styles/MediaSource.qml"
sed -i '/MediaSource/d' "$out/styles/qmldir"
python3 - "$here/notifications/NotificationCard.qml" "$out/Face.qml" <<'PY'
import sys
src = open(sys.argv[1], encoding="utf-8").read()
for old, new in (('import "../../components"\n', 'import "parts"\n'), ('import "../../styles"\n', 'import "styles"\n')):
    assert src.count(old) == 1, old
    src = src.replace(old, new)
open(sys.argv[2], "w", encoding="utf-8").write(src)
PY
cp "$here/LICENSE" "$out/LICENSE"
