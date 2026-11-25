# Architecture

## Idea

Ryoku ships a Quickshell shell under `/usr/share/ryoku/config/quickshell/`. It
materializes that into `~/.config/quickshell/` and merges a user **overlay** on
top: `~/.config/ryoku/user_edits/quickshell/`. A file in the overlay replaces the
shipped file with the same relative path. This repo is the source of truth for
the parts of that overlay the owner cares about; `install.sh` mirrors them in.

Docks are the exception: a dock is a self-contained product (one folder with a
`Dock.qml`) that the shell loads through its dock host, like a RyoStore dock.

## Parts

| Path | Installed to | What it does |
| --- | --- | --- |
| `notifications/NotificationCard.qml` | overlay `modules/notifications/` | Restyled card: flat `Theme.surface`, no border, roomy padding, avatar, pill actions, 2px countdown outline, hover pause. Fork of the shipped card; same API. |
| `notifications/NotificationPopups.qml` | overlay `modules/notifications/` | Popup column (layer namespace `ryoku-notifications`). Overlay copy of the shipped file. |
| `notifications/WindowRounding.js` | overlay `modules/notifications/` | Caches Hyprland `decoration:rounding` for 5 s so cards match window corners. User-only file. |
| `notifications/STYLE.md` | not installed | Full spec, reapply steps, reference code, changelog for the card. |
| `services/Notifs.qml` | overlay `services/` | Notification service overlay; adds `pausePopup` / `resumePopup`. |
| `docks/<id>/` | see `DOCKS.md` | One dock per folder. |

## Data flow (notifications)

`notify-send` / an app -> D-Bus -> the shell's `Notifs` service (the only
notification server on the bus) -> `NotificationPopups.qml` (layer
`ryoku-notifications`) -> one `NotificationCard` per popup. The history panel
(`MenuNotifications.qml`) reuses the same card.

## Constraints that shape the code

- The card keeps the shipped API: properties `notif`, `compact`, `expanded`,
  `unifiedFrame`, `us`, `lifespanMs`, signal `actionInvoked()`, function `n()`.
  With `unifiedFrame: true` it draws no background, border or countdown.
- No blur layer rule for `ryoku-notifications` in `~/.config/hypr/user.lua`.
  The card is opaque on purpose.
- Colours come only from `Theme` (follows matugen when the theme is
  "Wallpaper").
- RyoStore notification cards use a different contract (`required property var
  notification`, `Card.qml`) and cannot keep timers. This fork is **not** a
  store package. See `RYOKU-CONTEXT.md`.
