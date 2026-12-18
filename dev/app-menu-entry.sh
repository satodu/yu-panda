#!/usr/bin/env bash
# Install the "Yu Settings" menu entry, pointing at this repo's app.
# The app is not copied: if the repo moves, run this again.
#
# Usage: install-app.sh [--dry-run] [--target <applications-dir>]
#   --dry-run   print the entry and the destination, change nothing
#   --target    directory to write to instead of ~/.local/share/applications
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
dir="${XDG_DATA_HOME:-$HOME/.local/share}/applications"
dry=0

while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) dry=1 ;;
    --target)
      [ $# -ge 2 ] && [ -n "$2" ] || { echo "install-app.sh: --target needs a directory" >&2; exit 2; }
      dir="$2"; shift ;;
    -h|--help) sed -n '2,7p' "$0"; exit 0 ;;
    *) echo "install-app.sh: unknown option: $1" >&2; exit 2 ;;
  esac
  shift
done

# The notification preview draws the real card, which uses the shell's
# MaterialIcon. It lives outside the repo, so the link is made here.
icon="${XDG_CONFIG_HOME:-$HOME/.config}/quickshell/shell/components/MaterialIcon.qml"
link="$here/preview/components/MaterialIcon.qml"
if [ "$dry" -eq 1 ]; then
  echo "would link $link -> $icon"
elif [ -f "$icon" ]; then
  ln -sfn "$icon" "$link"
else
  echo "install-app.sh: no $icon; the notification preview stays unavailable" >&2
fi

qml="$here/shell.qml"
[ -f "$qml" ] || { echo "install-app.sh: not found: $qml" >&2; exit 1; }
case "$qml" in
  *$'\n'*) echo "install-app.sh: the repo path contains a newline" >&2; exit 1 ;;
esac

# Quote one Exec argument (Desktop Entry Specification): backslash-escape the
# reserved characters, double every backslash for the string value, and write a
# literal % as %%.
exec_arg() {
  printf '%s' "$1" \
    | sed -e 's/[\\"`$]/\\&/g' -e 's/\\/\\\\/g' -e 's/%/%%/g' -e 's/^/"/' -e 's/$/"/'
}

entry="[Desktop Entry]
Type=Application
Version=1.0
Name=Yu Settings
Comment=Yu Panda style and the options of the launcher, dock, top bar and notifications
Comment[pt_BR]=Estilo do Yu Panda e opções do launcher, da dock, da barra superior e das notificações
Exec=qs -n -p $(exec_arg "$qml")
Icon=preferences-desktop-theme
Terminal=false
Categories=Settings;DesktopSettings;"

out="$dir/yu-panda.desktop"

if [ -f "$out" ] && printf '%s\n' "$entry" | cmp -s - "$out"; then
  echo "same     $out"
elif [ "$dry" -eq 1 ]; then
  echo "dry run: nothing will be changed"
  echo "would write $out:"
  printf '%s\n' "$entry"
else
  mkdir -p "$dir"
  printf '%s\n' "$entry" > "$out"
  echo "written  $out"
fi
