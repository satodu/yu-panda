# RyoStore

Nothing is published. This is what the repo holds for a submission and what is
left to do.

## What is here

| Item | Folder | Words and licence |
| --- | --- | --- |
| Bar style `yu-bar` | `barstyles/yu-bar/` | `store/barstyles/yu-bar.json` |
| Launcher `yu-launcher` | `launchers/yu-launcher/` | `store/launchers/yu-launcher.json` |
| Dock `yu-dock` | `docks/yu-dock/` | `store/docks/yu-dock.json` |
| Notification `yu-card` | `notifications/yu-card/` | `store/notifications/yu-card.json` |
| On-screen display `yu-osd` | `osds/yu-osd/` | `store/osds/yu-osd.json` |
| Super+Esc panel `yu-menu` | `sidebars/yu-menu/` | `store/sidebars/yu-menu.json` |
| Colour schemes (3) | `colorschemes/` | rows written by `dev/scheme-local.sh` |

`dev/<kind>-local.sh` packs an item into the local ryostore checkout, copying
`LICENSE` and taking the registry row from `store/` (`dev/store-entry.py`).
`yu-card` is built from `notifications/NotificationCard.qml`
(`dev/notification-stage.sh`), so the card has one source.

## Check

```sh
dev/store-check.sh
```

Runs `tests/validate-catalogue.sh` and `tools/security-screen.py` on a temporary
copy of the checkout, and fails while a preview is still a stand-in.

## Before publishing

- [ ] Real screenshots: `dev/store-shot.sh bar|launcher|dock|card|osd`. The five
      `assets/preview.webp` now are off-screen renders with example data.
- [ ] Push this repo: every `upstream` link and the Yu Settings install command
      point at `github.com/satodu/yu-panda`.
- [ ] Try on the real desktop: two monitors, held restart and shut down, calendar
      events, KDE Connect with a phone (notifications, dismiss, browse, send,
      pairing), the store card with real notifications.
- [x] niri is not served: every row declares `"windowManager": "hyprland"`, so
      the Store greys the items out elsewhere.
- [ ] Accept maintenance: updates, reports and a contact are yours.

## Submit (only when the owner asks)

Fork `ryoku-dev/ryostore`, copy each packed folder and its registry row, run
`tests/validate-catalogue.sh` and `python3 tools/security-screen.py --root .`,
and open a pull request (or use the submission form).

`ryoku plugin share` is for plugins, not for these items.
