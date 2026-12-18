# Docks

A dock is the strip of app icons on a screen edge, shared by every bar style.
Source of truth for the contract: `ryoku-dev/ryostore/docks/AUTHORING.md`
(read it live: `gh api repos/ryoku-dev/ryostore/contents/docks/AUTHORING.md -H
"Accept: application/vnd.github.raw"`). Reference implementation on this machine:
`~/.local/share/ryoku/docks/engawa/`.

In this repo a dock is one component of the yu-panda item, under
`package/qml/components/dock/<id>/`. The only dock so far is `yu-dock`.

## Folder per dock

```
package/qml/components/dock/<id>/
  Main.qml              the dock (required; the component's entry)
  component.toml        component id and kind
  *.qml, lib/*.js       helpers, inside the folder only
  styles/, assets/      see "yu-dock" below
```

`<id>`: lowercase letters, digits, dashes. Reserved: `ryoku`, `python`, `shima`,
`ii`, `none`.

The per-component README is `docs/components/yu-dock.md`. The store preview for
the whole item is `package/preview.webp`.

## Contract

The shell loads the dock once per monitor. Root is an `Item` (width 0, height 0)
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

## Dev loop (local, no publishing)

The loop is the item loop in `docs/WORKFLOW.md`:

1. Edit the dock under `package/qml/components/dock/<id>/`. If the change is in a
   shared file (for example `styles/`), edit its source and run
   `dev/sync-shared.sh`.
2. `dev/package-local.sh check`: the shared copies must be in step and the
   package must pass `ryostore test package --check`.
3. `dev/package-local.sh install` puts the item on this machine. It selects
   nothing, so pick the dock yourself in Edit desktop -> Dock (Design section).
4. Watch `qs log -c shell -f` and `~/.local/state/ryoku/surfaces/shell.log`.
5. When done: `dev/package-local.sh remove`.

Nothing here is published. Do not hand-write anything under
`~/.local/state/ryoku/store/`; that belongs to `ryostore`.

The v1 loop, which copied a dock into a separate store checkout, is retired. Do not
follow any older notes that describe it.

## yu-dock

`package/qml/components/dock/yu-dock/` is one dock with three looks. It reads the
active style (`~/.config/yu-panda/style.json`) and changes live. It may be split
into one dock per style later.

- A dock may not import outside its folder, so `Main.qml` does `import "styles"`.
  The `styles/` folder is a copy made by `dev/sync-shared.sh` from the one source
  in the bar component (`YuStyle.qml`, `StyleLoader.qml`, `qmldir`, `prefs.js`,
  `*/Style.qml`). Never edit the copy.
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
- The dock needs `Quickshell.Io` (`FileView`, and a `Process` that runs `mkdir -p`)
  through `YuStyle`. That module is not on the allowed import list above. Check
  this against the store's security checks before any publication.

## Checklist before calling a dock done

- Works on all four edges and at icon sizes 32 to 64.
- Magnification and auto-hide follow the shared settings.
- Click opens/focuses, middle-click opens a new window, right-click shows the
  Ryoku menu (Open/New, Pin/Unpin, Close).
- Follows a colour scheme change and reduced motion.
- Stays click-through outside what it draws.
- Stage Editor shows it live.
