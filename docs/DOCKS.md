# Docks

A dock is the strip of app icons on a screen edge, shared by every bar style.
Source of truth for the contract: `ryoku-dev/ryostore/docks/AUTHORING.md`
(read it live: `gh api repos/ryoku-dev/ryostore/contents/docks/AUTHORING.md -H
"Accept: application/vnd.github.raw"`). Reference implementation on this machine:
`~/.local/share/ryoku/docks/engawa/`.

## Folder per dock

```
docks/<id>/
  Dock.qml              the dock (required)
  *.qml, lib/*.js       helpers, inside the folder only
  README.md
  LICENSE               undecided for this repo, ask the owner
  assets/preview.webp   real screenshot (store art, not installed)
```

`<id>`: lowercase letters, digits, dashes. Reserved: `ryoku`, `python`, `shima`,
`ii`, `none`.

## Contract

The shell loads `Dock.qml` once per monitor. Root is an `Item` (width 0, height 0)
holding the windows. It declares:

- `required property var screen`
- `property bool surfaceVisible` (hide windows when false)
- `property bool stageEditing` (Stage Editor: stay revealed, move to
  `WlrLayer.Overlay`, draw inside a `StageFramedLayer`)

Everything the dock shows comes from `Dock` in `shell.services`:
`Dock.resolve(Dock.pinnedOrStarter())`, `Dock.iconFor(id)`, `Dock.countFor(id)`,
`Dock.activeClass`, `Dock.anyFocused`, `Dock.activate(id)`, `Dock.openMenu(...)`.
Shared settings: `Dock.resolvedEdge()`, `Dock.cfg("size", 44)`,
`Dock.cfg("autohide", true)`, `Dock.cfg("magnify", true)`.

Windows: `PanelWindow` anchored to the edge, `WlrLayer.Top`,
`exclusiveZone` = depth when not auto-hiding (0 otherwise), input mask limited to
what is drawn, stand aside on fullscreen
(`Wm.outputHasFullscreen(screen.name)`).

Allowed imports: `QtQuick`, `QtQuick.Layouts`, `QtQuick.Controls`,
`QtQuick.Shapes`, `QtQml`, `Quickshell`, `Quickshell.Wayland`,
`Quickshell.Widgets`, `shell.services`, `shell.modules.stage.frame`, `stage`,
`Ryoku.Ui.Singletons` (`Tokens`, `Wm`, `I18n`). No compositor-specific code: the
same dock runs on Hyprland and niri. A relative import must not leave the folder.

Use `Tokens` for colour, type, spacing, motion (`Tokens.snap`, `Tokens.move`,
`Tokens.dur(ms)`).

## Traps

- Never name a property `left`, `right`, `top`, `bottom`, `horizontalCenter`,
  `verticalCenter`, `baseline` (QML: "Cannot override FINAL property").
- In a `Repeater` delegate, `foo: foo` binds a property to itself. Rename the
  outer id.
- A dock that fails to load falls back to Ryoku's own and logs
  `dock: the store dock <id> did not load` in
  `~/.local/state/ryoku/surfaces/shell.log`.

## Dev loop (private, no publishing)

Result of testing (T0.2): copying a dock into `~/.local/share/ryoku/docks/<id>/`
does not make it pickable. That folder is only the installed copy of a store
dock, not what the shell reads. Found by reading the shipped shell source
(`~/.local/share/ryoku/rashin/source/quickshell/`) and the state of the one
installed dock, `engawa`. No test dock was installed, so nothing needed
cleanup.

How the shell finds a dock:

- The picker (`stage/modules/ii/editMode/EditDockDesignPicker.qml`) lists the
  built-in designs plus the items of `ryostore catalog --category docks`. It
  never scans a folder. A dock the catalog does not know is not listed.
- The host (`shell/modules/dock/UniversalDockHost.qml`) runs a store dock from
  `~/.local/state/ryoku/store/dock-views/<id>/<sha256>/Dock.qml`. It finds that
  path from a row in `~/.local/state/ryoku/store/docks.json` (`id`, `version`,
  `view`). `shell/services/lib/storeview.js` rejects a row with no version or
  a view path that is not `dock-views/<id>/<64 hex digits>`, and the host then
  draws the Ryoku dock.
- `ryostore install docks <id>` writes both: the files under
  `~/.local/share/ryoku/docks/<id>/` with a lock file
  `~/.local/share/ryoku/docks/.ryostore-lock-<id>`, a receipt at
  `~/.local/state/ryoku/store/docks/<id>.json` (file list with sha256), the
  view under `dock-views/`, and the `docks.json` row.

Do not hand-write `docks.json`, the receipt, the lock or the view folder. They
belong to `ryostore`, and a wrong digest or row silently falls back to the
Ryoku dock. The only route that goes through `ryostore` without publishing is:

1. Write `docks/<id>/Dock.qml` here (plus `manifest.json`, which `ryostore`
   expects for a product).
2. Clone `ryoku-dev/ryostore`, add the dock under `docks/<id>/` plus a
   `registry.json` entry, run `tools/pack-product.py docks/<id>`.
3. Point `ryostore` at that checkout. The value is a `file://` URL:
   `echo "file://<path to checkout>" > ~/.config/ryoku/ryostore-base`.
   The file does not exist by default and is user-owned. For one session,
   `RYOSTORE_BASE="file://<path>"` works instead (from the ryostore repo's
   `DEVELOP.md`).
4. `ryostore catalog --category docks` must now list the dock. Then
   `ryostore install docks <id>`.
5. Pick it in Edit desktop -> Dock (Design section).
6. Watch `qs log -c shell -f` and `~/.local/state/ryoku/surfaces/shell.log`.
7. After a change: bump `version` in the registry entry, repack, press Update
   on the dock's card (or reinstall). Installed copies update only when the
   version moves.
8. When done: `ryostore remove docks <id>`, then
   `rm ~/.config/ryoku/ryostore-base`.

Shortcut: `dev/dock-local.sh <id>` does steps 2 to 4 and 7 in one go. It copies
`docks/<id>/` (or `dev/fixtures/<id>/`) into the checkout, adds the registry
entry or bumps its patch version, repacks, points `ryostore-base` at the
checkout if needed and installs. `dev/dock-local.sh <id> remove` uninstalls. The
checkout defaults to `../ryostore` (a sibling of this repo, under `satodu/`);
override with `RYOSTORE_CHECKOUT`. `dev/fixtures/yu-test/` is a throwaway dock
(the store template) for trying the loop. The checkout is outside this repo and
is never committed here.

Verified 2026-11-25 with a throwaway dock `yu-test` (a copy of the store
template), checkout at `../ryostore` (sibling of this repo): the catalog listed
it, `ryostore install docks yu-test` ran download, extract, verify and apply, and
it wrote the files, a view folder and a row in `docks.json`. Nothing was
published. It then showed up in Edit desktop -> Dock (confirmed by the owner). The script
creates `ryostore-base` on demand; remove it when not testing so the store
tracks the real catalogue again.

## yu-dock

`docks/yu-dock/` is one dock with three looks. It reads the active style
(`~/.config/yu-panda/style.json`) and changes live. It may be split into one
dock per style later. Details are in `docks/yu-dock/README.md`.

- A dock may not import outside its folder, so `Dock.qml` does `import "styles"`
  and `dev/dock-local.sh` copies `styles/` (`YuStyle.qml`, `StyleLoader.qml`,
  `qmldir`, `prefs.js`, `*/Style.qml`) into `<checkout>/docks/<id>/styles/` for any dock
  with that import line. `styles/` in this repo stays the only source. Never
  commit the copy.
- The dock has its own settings in `~/.config/yu-panda/dock.json`, read live
  and kept per style: `{"floating": true, "styles": {"galdr": {"media": true}}}`
  (merge rules in `styles/prefs.js`). Yu Settings (`app/`) has the switches
  ("Dock flutuante", "Mostrar música", "Decorações laterais"). Missing or
  invalid means off, except `decor`, which is on unless `false`.
  `dev/dock-prefs-e2e.sh` checks the reading off screen.
- The music pill and card use `Media` and `Music` from `shell.services`.
  `AUTHORING.md` allows the shell's services but documents neither, so a Ryoku
  update could change them. The dock does not use `MusicPreview` (Ryoku's own
  card) and ignores Ryoku's own `dock.media` setting.
- The card lives in the dock's own window, which is made deep enough for it
  while the `media` setting is on. It is not a second `PanelWindow`: one window
  gives one coordinate space and keeps the pointer path from pill to card inside
  one input mask.
- Update an installed copy by running `dev/dock-local.sh yu-dock` again: it bumps
  the version, repacks and reinstalls.
- Because of this the repo folder does not load by itself. Test the packaged
  copy.
- A change in `styles/` reaches the installed dock only after the script runs
  again.
- It needs `Quickshell.Io` (`FileView`, and a `Process` that runs `mkdir -p`)
  through `YuStyle`. That module is not on the allowed import list above. The
  ryostore security screen reported nothing for the packed dock (checked
  2026-11-27 on a scratch copy), but check this before any publication.
- The local registry entry that the script creates is enough for packing. It
  fails `tests/validate-store.py` (no https `upstream`, no preview image), which
  matters only for publication.

## Checklist before calling a dock done

- Works on all four edges and at icon sizes 32 to 64.
- Magnification and auto-hide follow the shared settings.
- Click opens/focuses, middle-click opens a new window, right-click shows the
  Ryoku menu (Open/New, Pin/Unpin, Close).
- Follows a colour scheme change and reduced motion.
- Stays click-through outside what it draws.
- Stage Editor shows it live.
