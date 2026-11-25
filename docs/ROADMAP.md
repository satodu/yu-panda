# Roadmap

## Done

- Notification card: flat `Theme.surface`, no blur, no border (removed
  2026-11-25), roomy padding, window-rounding corners, avatar, pill actions,
  accent countdown outline, pause on hover.
- `Notifs.qml` overlay: `pausePopup` / `resumePopup`.
- Repo bootstrapped with agent docs and `install.sh`.

## Next (first goal): docks

1. Decide the art concept for dock #1 (Oriental Brutalismo, Galdr or Shizuka).
2. Study the reference dock `engawa` and the dock template in the store repo.
3. Build a minimal `docks/<id>/Dock.qml`: plank, icons from `Dock`, active
   indicator, hover tag.
4. Verify the local install path for a private dock (see `DOCKS.md`, "Dev loop").
5. Add magnification, auto-hide, all four edges, Stage Editor support.
6. Take a real screenshot for `assets/preview.webp`.

## Later, in no order

- More docks, one per art concept.
- OSD, sidebar or launcher in the same style.
- Optional: package a card or dock for RyoStore from this repo (public PR; only
  if the owner asks).
- Optional: a full bar style, if separation from the base shell is wanted.

## Open decisions

- Repo licence (none set).
- Dock id and name.
- Whether to keep the notification fork or move it into a bar style later.
