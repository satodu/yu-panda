# Workflow

## Edit, apply, test

1. Edit files in this repo (never in `~/.config/quickshell` or `/usr/share/ryoku`).
2. `./install.sh` copies them to the overlay, runs `ryoku materialize` and
   `ryoku-shell reload`.
3. If the shell crashes once during reload ("Not restarting to avoid a crash
   loop" or an OpenSSL / `QCryptographicHash` error), wait a few seconds; the
   daemon restarts it. Confirm with `hyprctl layers | grep ryoku-widgets`.
4. Test notifications (popups do not show while Do Not Disturb is on; check
   `"dnd"` in `~/.local/state/ryoku/flags.json`):

   ```sh
   notify-send -a Test -i firefox "Title" "A longer body to check wrapping."
   notify-send -a Discord -u critical "Urgent" "Critical test"
   ```

   Avoid `-A`: it blocks the terminal waiting for a click.
5. Errors: `journalctl --user -u ryoku-shell --since "-1min" | rg -i notif`,
   `qs log -c shell -f`.

## Test the app, the launcher and the dock settings

All run off screen against temporary settings; they do not touch the desktop.

```sh
node --test dev/launcher-lib.test.mjs   # merge rules and launcher logic
dev/app-e2e.sh <out-dir>                # clicks through Yu Settings, renders every page
dev/launcher-e2e.sh                     # keys and per-style options in the launcher
dev/dock-prefs-e2e.sh                   # the dock follows style and file
```

## Undo

- One overlay file: `ryoku reset quickshell/shell/<path-inside-shell>`.
- Whole card: reset `modules/notifications/NotificationCard.qml` and
  `NotificationPopups.qml`, delete `WindowRounding.js` from the overlay, reset
  `services/Notifs.qml`, then `ryoku materialize` and `ryoku-shell reload`.

## Keeping up with Ryoku updates

Ryoku may change the shipped files this repo forks. After a `ryoku update`:

```sh
diff /usr/share/ryoku/config/quickshell/shell/modules/notifications/NotificationCard.qml \
     notifications/NotificationCard.qml
```

Port new properties, signals, imports or behaviour into the fork, keep the style,
rerun `./install.sh`. Same for `NotificationPopups.qml` and `services/Notifs.qml`.
`ryoku doctor` reports drift.

## Working from Orca

This repo is meant to be opened as an Orca workspace. Keep changes small and
independent per folder (`docks/<id>/`, `notifications/`, `services/`), so
several agents or worktrees do not collide. Docs live in `docs/`; update
`ROADMAP.md` when a piece lands.

## Git

- Remote `origin`: `git@github.com:satodu/yu-panda.git`, branch `main`.
- Conventional Commits. No AI attribution in commits, PRs or docs.
- Do not push or publish unless the owner asks.
