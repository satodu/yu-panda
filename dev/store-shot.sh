#!/usr/bin/env bash
# Take a real screenshot for a store item: wait, drag a rectangle over the part
# to show, and it is saved as that product's assets/preview.webp. Nothing leaves
# the machine.
# Usage: dev/store-shot.sh <bar|launcher|dock|card|osd|menu> [seconds-to-wait] [area]
# area: "X,Y WxH", or "top:N" for the top N pixels of the focused monitor (a
# bar and its hover panel); without it, drag a rectangle.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
usage="usage: dev/store-shot.sh <bar|launcher|dock|card|osd|menu> [seconds]"
case "${1:?$usage}" in
  bar) product=barstyles/yu-bar ;;
  launcher) product=launchers/yu-launcher ;;
  dock) product=docks/yu-dock ;;
  card) product=notifications/yu-card ;;
  osd) product=osds/yu-osd ;;
  menu) product=sidebars/yu-menu ;;
  *) echo "$usage" >&2; exit 2 ;;
esac
wait="${2:-5}"
for tool in grim slurp python3; do
  command -v "$tool" >/dev/null || { echo "store-shot.sh: $tool is not installed" >&2; exit 1; }
done
python3 -c 'import PIL' 2>/dev/null || { echo "store-shot.sh: python-pillow is not installed" >&2; exit 1; }

echo "Open what you want to show. Selection starts in $wait s."
sleep "$wait"
case "${3:-}" in
  "") area="$(slurp)" ;;
  top:*)
    command -v hyprctl >/dev/null && command -v python3 >/dev/null || { echo "store-shot.sh: top:N needs hyprctl" >&2; exit 1; }
    area="$(hyprctl monitors -j | python3 -c '
import json, sys
n = int(sys.argv[1])
m = next((m for m in json.load(sys.stdin) if m.get("focused")), None)
if m is None:
    sys.exit(1)
print("%d,%d %dx%d" % (m["x"], m["y"], m["width"] / m.get("scale", 1), n))
' "${3#top:}")" ;;
  *) area="$3" ;;
esac
shot="$(mktemp --suffix=.png)"
trap 'rm -f "$shot"' EXIT
grim -g "$area" "$shot"
mkdir -p "$here/$product/assets"
python3 - "$shot" "$here/$product/assets/preview.webp" <<'PY'
import sys
from PIL import Image
image = Image.open(sys.argv[1]).convert("RGB")
image.thumbnail((1920, 1920))
image.save(sys.argv[2], quality=90)
PY
echo "saved $product/assets/preview.webp"
echo "Check it for private text (window titles, notifications, names) before committing."
