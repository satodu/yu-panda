#!/usr/bin/env bash
# Copy the yu-panda parts into the Ryoku overlay, then apply.
# Never writes to /usr/share/ryoku or ~/.config/quickshell.
# Docks are not installed here (see docs/DOCKS.md).
#
# Usage: install.sh [--dry-run] [--target <overlay-shell-dir>]
#   --dry-run   print actions, change nothing, skip materialize/reload
#   --target    overlay root to use instead of the real one; implies no
#               materialize/reload and no ~/.config/yu-panda
set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
dst="$HOME/.config/ryoku/user_edits/quickshell/shell"
dry=0
custom=0

while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) dry=1 ;;
    --target)
      [ $# -ge 2 ] || { echo "install.sh: --target needs a directory" >&2; exit 2; }
      dst="$2"; custom=1; shift ;;
    -h|--help) sed -n '2,9p' "$0"; exit 0 ;;
    *) echo "install.sh: unknown option: $1" >&2; exit 2 ;;
  esac
  shift
done

# Copy one file into a destination dir. Skips when identical (idempotent).
put() {
  local src="$1" dir="$2" out="$2/$(basename "$1")"
  if [ -f "$out" ] && cmp -s "$src" "$out"; then
    echo "same     $out"
    return
  fi
  if [ "$dry" -eq 1 ]; then
    echo "would copy $src -> $out"
  else
    mkdir -p "$dir"
    cp "$src" "$out"
    echo "copied   $out"
  fi
}

mk() {
  if [ -d "$1" ]; then return; fi
  if [ "$dry" -eq 1 ]; then echo "would mkdir $1"; else mkdir -p "$1"; fi
}

[ "$dry" -eq 1 ] && echo "dry run: nothing will be changed"
echo "overlay: $dst"

# Notifications and services.
for f in NotificationCard.qml NotificationPopups.qml WindowRounding.js; do
  put "$here/notifications/$f" "$dst/modules/notifications"
done
put "$here/services/Notifs.qml" "$dst/services"

# styles/ goes in as a new folder of its own (qmldir + singletons), so no
# shipped file is replaced. Copied generically; NOTES.md and README.md skipped.
if [ -d "$here/styles" ]; then
  while IFS= read -r -d '' f; do
    rel="${f#"$here/styles/"}"
    case "$(basename "$f")" in NOTES.md|README.md) continue ;; esac
    d="$(dirname "$rel")"; [ "$d" = . ] && d="" ; put "$f" "$dst/styles${d:+/$d}"
  done < <(find "$here/styles" -type f -print0 | LC_ALL=C sort -z)
else
  echo "skip     styles/ (not found)"
fi

# Settings dir for the style service (style.json is not created here).
if [ "$custom" -eq 0 ]; then
  mk "$HOME/.config/yu-panda"
fi

if [ "$dry" -eq 1 ] || [ "$custom" -eq 1 ]; then
  echo "skipped ryoku materialize and ryoku-shell reload"
  exit 0
fi

ryoku materialize
ryoku-shell reload
echo "yu-panda applied. Test: notify-send -a Test -i firefox 'Title' 'Body'"
