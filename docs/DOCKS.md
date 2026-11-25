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

1. Write `docks/<id>/Dock.qml` here.
2. Make it installable locally. Either:
   - copy it to `~/.local/share/ryoku/docks/<id>/` (the place a store install
     lands; confirm the exact receipt/lock behaviour before relying on it), or
   - clone `ryoku-dev/ryostore`, add the dock under `docks/<id>/` plus a
     `registry.json` entry, run `tools/pack-product.py docks/<id>`, set
     `~/.config/ryoku/ryostore-base`, then `ryostore install docks <id>`.
3. Pick it in Edit desktop -> Dock.
4. Watch `qs log -c shell -f` and `shell.log`.
5. Remove the override when done: `rm ~/.config/ryoku/ryostore-base`.

Step 2 is still unverified for a purely local dock. Test it and record the
result here.

## Checklist before calling a dock done

- Works on all four edges and at icon sizes 32 to 64.
- Magnification and auto-hide follow the shared settings.
- Click opens/focuses, middle-click opens a new window, right-click shows the
  Ryoku menu (Open/New, Pin/Unpin, Close).
- Follows a colour scheme change and reduced motion.
- Stays click-through outside what it draws.
- Stage Editor shows it live.
