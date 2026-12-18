# Architecture

## Idea

yu-panda is one Ryoku 2 store item. Its root is the package: everything that
ships lives under `package/`. The item declares its colour schemes in
`package/item.toml` and its components under `package/qml/components/<kind>/<id>/`.
Each component has a `Main.qml` and a `component.toml`, and the shell loads it
through its host for that kind (bar, dock, launcher, OSD, clipboard, notification
or sidebar). Nothing in the repo is copied into `~/.config/quickshell/` or
`/usr/share/ryoku/` by hand.

A component is self-contained: it may only import inside its own folder. Code
that more than one component needs has a single source and is copied into each
component that uses it (see "Shared code" below).

## Parts

| Path | What it does |
| --- | --- |
| `package/item.toml` | Item id, version, requirements, shell entry and the colour schemes it provides. |
| `package/data/colorschemes/yu-*.json` | The four colour schemes: Oriental Brutalismo, Galdr, Shizuka, Adwaita. |
| `package/qml/components/bar/yu-bar/` | Top bar with hover panels, power menu, calendar and KDE Connect. Its `app/` folder is Yu Settings. |
| `package/qml/components/dock/yu-dock/` | The dock: one dock with three looks, reading the active style. |
| `package/qml/components/launcher/yu-launcher/` | App launcher in the same styles. |
| `package/qml/components/osd/yu-osd/` | Volume and brightness pill. |
| `package/qml/components/clipboard/yu-clipboard/` | Clipboard panel. |
| `package/qml/components/notification/yu-card/` | Restyled notification card: flat `Theme.surface`, no border, roomy padding, avatar, pill actions, 2px countdown outline, hover pause. Same API as the shipped card. |
| `package/qml/components/sidebar/yu-menu/` | The Super+Escape panel. |
| `docs/components/<id>.md` | One README per component. |
| `docs/STYLE-notifications.md` | Full spec, reapply steps and reference code for the card. |
| `docs/styles/` | Style notes for Galdr, Oriental Brutalismo and Shizuka. |
| `docs/colorschemes-README.md` | Notes on the colour schemes. |

## Shared code

Some code is used by more than one component: the style definitions
(`YuStyle.qml`, `StyleLoader.qml`, `i18n.js`, `prefs.js`, one `Style.qml` per
style), the bar's `Look.qml` and parts, the launcher's `lib/` and assets, the dock
parts, the colour schemes and the kitty palettes used by Yu Settings.

Each shared piece has one source, under `package/qml/components/bar/yu-bar/`
(`styles/`, `Look.qml`, `parts/`, `lib/`), `package/qml/components/launcher/yu-launcher/`
(`lib/`, `Look.qml`, `assets/`, `parts/`), the dock's parts, `package/data/colorschemes/`
and `package/qml/components/bar/yu-bar/app/terminal-dark/`.

`dev/sync-shared.sh` writes the copies into each consumer (for example `styles/`,
`shared/`, `app/launcherlib/`, `app/dockparts/`, `app/colorschemes/`). The copies
are tracked in git, because the store checker only sees files inside each
component. Edit the source, run `dev/sync-shared.sh`, and never edit a copy.
`dev/sync-shared.sh --check` fails when a copy has drifted from its source;
`dev/package-local.sh check` runs that check first.

## Yu Settings (`package/qml/components/bar/yu-bar/app/`)

A standalone Quickshell window (`qs -p app/shell.qml`), drawn in the chosen
style: `Panel.qml` holds state and actions, `parts/` the controls, `pages/` one
file per page. Colours come from the scheme roles (`Look.qml`, which extends the
launcher's). Only the three style cards use their own palettes, read from the
colour schemes. The app reads a few shared files of the launcher (`BaseLook.qml`,
`launcherlib/`, `parts/Surface.qml`, `parts/Poly.qml`), copied in by the sync
script.

Settings in `~/.config/yu-panda/`:

| File | Content |
| --- | --- |
| `style.json` | `{"style": "<id>"}`, the chosen style |
| `app.json` | `{"useStyleColors": bool}` |
| `launcher.json`, `dock.json` | per-style options with a flat fallback (`styles/prefs.js`) |

## Data flow (notifications)

`notify-send` / an app -> D-Bus -> the shell's `Notifs` service (the only
notification server on the bus) -> the popup column (layer
`ryoku-notifications`) -> one `NotificationCard` per popup. The history panel
reuses the same card.

## Constraints that shape the code

- The card keeps the shipped API: properties `notif`, `compact`, `expanded`,
  `unifiedFrame`, `us`, `lifespanMs`, signal `actionInvoked()`, function `n()`.
  With `unifiedFrame: true` it draws no background, border or countdown.
- No blur layer rule for `ryoku-notifications` in `~/.config/hypr/user.lua`.
  The card is opaque on purpose.
- Colours come only from `Theme` (follows matugen when the theme is
  "Wallpaper").
- RyoStore notification cards use a different contract (`required property var
  notification`, `Card.qml`) and cannot keep timers. The `yu-card` component
  follows the Ryoku 2 component contract instead. See `RYOKU-CONTEXT.md`.
