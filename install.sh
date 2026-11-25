#!/usr/bin/env bash
# Copy the yu-panda parts into the Ryoku overlay, then apply.
# Never writes to /usr/share/ryoku or ~/.config/quickshell.
set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
dst="$HOME/.config/ryoku/user_edits/quickshell/shell"

mkdir -p "$dst/modules/notifications" "$dst/services"

cp "$here/notifications/NotificationCard.qml" \
   "$here/notifications/NotificationPopups.qml" \
   "$here/notifications/WindowRounding.js" \
   "$dst/modules/notifications/"
cp "$here/services/Notifs.qml" "$dst/services/"

ryoku materialize
ryoku-shell reload
echo "yu-panda applied. Test: notify-send -a Test -i firefox 'Title' 'Body'"
