# Roadmap

## Done

- Notification card: flat `Theme.surface`, no blur, no border (removed
  2026-11-25), roomy padding, window-rounding corners, avatar, pill actions,
  accent countdown outline, pause on hover.
- `Notifs.qml` overlay: `pausePopup` / `resumePopup`.
- Repo bootstrapped with agent docs.
- Ryoku 2 package: the repo is one store item (`package/`) with one folder per
  component, a shared-code sync (`dev/sync-shared.sh`) and a local loop
  (`dev/package-local.sh check | install | remove`). The v1 store categories were
  retired in Ryoku 2, and the v1 install loop went with them.
- Adwaita style: the fourth style, with its own colour scheme.
- Yu Clipboard: the clipboard panel component (`clipboard/yu-clipboard`).

## Shell plan

Preset, settings and power menu: see [PLANO-SHELL.md](PLANO-SHELL.md).

## Next (first goal): docks

1. Decide the art concept for dock #1 (Oriental Brutalismo, Galdr or Shizuka).
2. Study the reference dock `engawa` and the dock template in the store repo.
3. Build a minimal `package/qml/components/dock/<id>/Main.qml`: plank, icons from `Dock`, active
   indicator, hover tag.
4. Verify the local install path for a private dock (see `DOCKS.md`, "Dev loop").
5. Add magnification, auto-hide, all four edges, Stage Editor support.
6. Take a real screenshot for `package/preview.webp` (done for the item; repeat
   for each dock that ships on its own).

## Submission prep (RyoStore, not started)

Nothing is submitted. Before the owner asks for a RyoStore submission:

- README sections for the store page: "What it does", "How you use it" and
  "Why install it".
- Five screenshots, each at least 1280x720. `package/item.toml` has
  `screenshots = []` today.
- `[access]` declarations for each capability the item uses: commands,
  settings, files and clipboard.

## Open items

- Yu Settings as a declarative settings page: describe the pages and controls
  in data, so one page definition drives the layout, instead of hand-written
  QML per page.

## Later, in no order

- More docks, one per art concept.
- Optional: package a dock for RyoStore from this repo (public PR; only if the
  owner asks).
- Optional: a full bar style, if separation from the base shell is wanted.

## Open decisions

- Dock id and name.
- Whether to keep the notification fork or move it into a bar style later.
