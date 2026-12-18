# Workflow

## Edit, check, install

1. Edit files under `package/` in this repo (never in `~/.config/quickshell` or
   `/usr/share/ryoku`). If the file is a shared copy (`styles/`, `shared/`,
   `app/launcherlib`, `app/dockparts`, `app/colorschemes` and similar), edit its
   source instead and run `dev/sync-shared.sh`. See `AGENTS.md`, "Shared code".
2. Check the copies and the package:

   ```sh
   dev/package-local.sh check     # sync-shared --check, then ryostore test package --check
   ```

3. Install on this machine to see it run. This selects nothing and publishes
   nothing:

   ```sh
   dev/package-local.sh install   # sync-shared, git add package, ryostore test package
   ```

4. Remove it again when done: `dev/package-local.sh remove`.
5. If the shell crashes once during reload ("Not restarting to avoid a crash
   loop" or an OpenSSL / `QCryptographicHash` error), wait a few seconds; the
   daemon restarts it. Confirm with `hyprctl layers | grep ryoku-widgets`.
6. Test notifications (popups do not show while Do Not Disturb is on; check
   `"dnd"` in `~/.local/state/ryoku/flags.json`):

   ```sh
   notify-send -a Test -i firefox "Title" "A longer body to check wrapping."
   notify-send -a Discord -u critical "Urgent" "Critical test"
   ```

   Avoid `-A`: it blocks the terminal waiting for a click.
7. Errors: `journalctl --user -u ryoku-shell --since "-1min" | rg -i notif`,
   `qs log -c shell -f`.

## Test the components

The tests run off screen against temporary settings; they do not touch the
desktop. The e2e scripts copy one component to a temp dir and rename its
`Main.qml` to the name their driver uses (`Scene`, `Dock`, `Osd`, `Sidebar`,
`Card`).

```sh
node --test dev/app-i18n.test.mjs dev/launcher-lib.test.mjs dev/bar-lib.test.mjs
dev/app-e2e.sh <out-dir>                # clicks through Yu Settings, renders every page
dev/launcher-e2e.sh                     # keys and per-style options in the launcher
dev/dock-e2e.sh                         # dock on all four edges
dev/dock-prefs-e2e.sh                   # the dock follows style and file
dev/bar-e2e.sh                          # top bar, panels, power, calendar and phone
dev/notification-e2e.sh                 # the notification card
dev/osd-e2e.sh                          # the volume and brightness pill
dev/sidebar-e2e.sh                      # the Super+Escape menu
```

Known failures that predate the restructure are listed in `AGENTS.md`, "Tests".
Do not count them as new regressions.

## Undo

- The item is not in the desktop unless installed. `dev/package-local.sh remove`
  takes it off this machine.
- Nothing is edited by hand: the package loop writes only through `ryostore`, so
  there is no overlay file to reset.

## Keeping up with Ryoku updates

Ryoku may change the shipped files this repo forks. After a `ryoku update`:

```sh
diff /usr/share/ryoku/config/quickshell/shell/modules/notifications/NotificationCard.qml \
     package/qml/components/notification/yu-card/Main.qml
```

Port new properties, signals, imports or behaviour into the fork, and keep the
style. Run `dev/package-local.sh check` afterwards. The same comparison applies
to the popup column and the `Notifs` service when those forks change. `ryoku doctor`
reports drift.

## Working from Orca

This repo is meant to be opened as an Orca workspace. Keep changes small and
independent per component (`package/qml/components/<kind>/<id>/`), so several
agents or worktrees do not collide. Shared code is the exception: change its
source once, then run `dev/sync-shared.sh` in the same change. Docs live in
`docs/`; update `ROADMAP.md` when a piece lands.

## Git

- Remote `origin`: `git@github.com:satodu/yu-panda.git`, branch `main`.
- Conventional Commits. No AI attribution in commits, PRs or docs.
- Do not push or publish unless the owner asks.
