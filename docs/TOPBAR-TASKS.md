# Top bar tasks

Work plan for `yu-bar`, the yu-panda top bar in the three styles. The task rules
and the style contract in `docs/TASKS.md` apply.

Design source: `design/app-launcher.figcraft`, pages "Top Bar", "Top Bar Hover",
"Workspaces", "Sliders" and the "Barra superior" screens in "Yu Settings".
Previews in `design/previews/top-bar*/` and `design/previews/yu-settings/`.

## Verified facts (2026-11-27)

- A bar style is a RyoStore product (`../ryostore/barstyles/`). The shell loads
  its `Scene.qml` from the installed view; no shipped file is replaced.
- `Scene.qml` is one `PanelWindow` per monitor. It receives `modelData` (the
  screen), sets `exclusiveZone` and masks input to what it draws. `obi/Scene.qml`
  is the smallest example to read.
- `shell.services` provides `Config`, `Media`, `Weather`, `Audio`, `Tray`,
  `Battery` and the rest. Window manager calls go through `Wm`.
- A Store bar that fails to load is replaced by the shell's painted frame, so the
  desktop keeps a bar.
- The active style today is `qsbar` (`barStyle` in `~/.config/ryoku/shell.json`).

- A Store bar is picked in Ryoku Settings, page Bar Studio, card BAR STYLE: the
  "Yu Bar" tile, then Save (an unsaved close puts the old bar back). The command
  form is `ryoku-shell barstyle yu-bar`; back with `ryoku-shell barstyle qsbar`.
  Neither command was run here. `ryostore catalog --category barstyles` lists
  both `yu-bar` and `qsbar` as installed.
- `ryostore install barstyles yu-bar` does not change `barStyle`.
- Panel data: processes from `top -b -n 2`, the address from `ip -j -4 route
  get`, speeds from `Sysinfo`, weather and the next days from `Weather`, "most
  used" apps from the launchers' usage counts.
- Off screen the real `Wm` facade crashes Quickshell, and so does the `Audio`
  service without PipeWire, so tests use stand-ins for both.

## Options (per style, `~/.config/yu-panda/bar.json`)

Same merge rule as `launcher.json`: `styles.<id>`, then the top level, then the
default.

| Key | Values | Default |
| --- | --- | --- |
| `format` | `full`, `islands` | `full` |
| `height` | `28` to `60`, in steps of 4 | `48` |
| `workspaces` | `a`, `b`, `c` (see the "Workspaces" page) | `a` |
| `windowTitle`, `media`, `stats`, `weather` | boolean | `true` |
| `battery` | boolean | `true` |
| `leftButton` | `menu`, `launcher`, `none` (an old `launcherButton: false` means `none`) | `menu` |
| `settingsButton` | boolean | `true` |
| `tray` | boolean | `true` |
| `layout` | `{left, middle, right, hidden}`, lists of item ids; when saved it replaces the on/off keys | from the on/off keys |
| `workspaceCount` | 3, 5, 7, 9 | 5 |
| `workspaceDot`, `batteryPercent`, `volumePercent`, `phoneBattery`, `trayAlert` | boolean | `true` |
| `windowWidth` | `small`, `medium`, `full` | `full` |
| `mediaWidth`, `traySize` | `small`, `medium`, `large` | `medium` |
| `statsShow` | `both`, `cpu`, `memory` | `both` |
| `batteryScope` | `all`, `laptop`, `wireless` | `all` |
| `trayMax` | 0 to 10 (an old `trayMode: "arrow"` means 0) | 5 |
| `trayColor` | `style`, `original` | `style` |
| `showWorkspaces`, `clock`, `date`, `bluetooth`, `network`, `volume`, `notifications`, `power`, `phone` | boolean | `true` |

Keys, defaults and the merge are `bar()` in `styles/prefs.js`, shared with the
app. `height` is the full bar's height (islands reserve a little more). The bar is
laid out at that real size (`unit` in `Look.qml`), never scaled as a whole, so
text stays sharp; panels keep their size, and the music title shrinks when room
runs out.
`windowTitle` only applies to the full bar. The settings button opens the
desktop entry `yu-panda` and is hidden when that entry is not installed.

## Phases

| Id | Task | Done when | Status |
| --- | --- | --- | --- |
| B0 | scaffold `barstyles/yu-bar/`, `dev/bar-local.sh`, install, check how to select it | the empty bar shows and can be switched back | done, not selected on the desktop |
| B1 | options (`styles/prefs.js`), `Prefs.qml`, `Look.qml`, tests | options and style apply live | done |
| B2 | bar items: launcher, workspaces (9 models), window title, clock and weather, media, CPU and memory, status, settings button | both formats match the previews with live data | done, checked off screen |
| B3 | **checkpoint: the owner approves the bar on the real desktop** | | waived by the owner |
| B4 | styled slider per style | matches the "Sliders" page, drag and wheel work | done |
| B5 | hover panels: clock, media, system, volume | open on hover, pin on click, close on Esc | done |
| B6 | hover panels: Bluetooth, network, notifications, power, launcher, workspaces, window | same | done |
| B7 | "Barra superior" page in Yu Settings | options apply live | separate task |
| B8 | off-screen renders, input test, two monitors | report | done, two monitors only simulated |

## How it behaves

- Resting the pointer on an item opens its panel (350 ms); leaving closes it.
- A click, or any press inside a panel, pins it. A pinned panel takes the
  keyboard until Escape, a second click on the item or a click outside. Only one
  monitor holds a pinned panel.
- Click actions instead of pinning: workspace (switch), launcher button, when chosen (open
  the launcher), settings button, the pause button. The wheel works on the
  workspaces, the volume item and every slider.
- The music is part of the middle: right after the clock, which stays centred.
- A panel leaves in its style's way (`exitMs`: shutter, cut of light, ink
  dissolve). While leaving it takes no input and has already stopped its
  actions and sampling; a hidden bar or reduced motion removes it at once.
- Close window needs two activations. In the power menu, log out (0.9 s),
  restart and shut down (1.4 s) are held with the pointer or Enter; letting go,
  Escape or closing the panel cancels. The action runs 0.65 s after the tile
  fills, once the closing mark has shown.
- The calendar reads Ryoku's own events and holidays (`Events`, `Holidays`):
  any month, add and remove events, next holiday, week numbers, year progress.
- Phone (KDE Connect): `bin/kde-poll.sh` reads the session bus every 15 s, 3 s
  with the panel open; actions are `kdeconnect-cli` and `busctl` calls, `zenity`
  chooses files. Adapted from the owner's `ryoku-plugin-kdeconnect-status` (MIT,
  see `lib/phone.LICENSE`). Transfer progress is not reported. Notifications,
  dismiss, browse and pairing are not yet tried against a real phone.
- Nothing is sampled for a closed panel, a hidden bar or under a fullscreen
  window.

## Left out or different from the design

- The phone panel says "Sending" for 5 s instead of a progress bar.
- The launcher panel shows "Most used" (there is no record of recent apps) and
  no shortcut text.
- A wired machine shows "Wired network", no Wi-Fi switch and "Network settings".
  A network that needs a password opens the Hub.
- Colours follow the active scheme; the previews use `colorschemes/`.
- The Ryoku font scale and interface scale do not resize the bar.
- Below about 1300 px of width the centre and the right side can overlap.

## Test and install

| Command | What it does |
| --- | --- |
| `node --test dev/bar-lib.test.mjs` | pure logic, translations, service members |
| `dev/bar-preview.sh [dir]` | PNG renders of both formats and every panel |
| `dev/bar-e2e.sh` | pointer and keyboard over stand-in services |
| `dev/bar-real.sh [dir]` | load over the shell's real services |
| `dev/bar-local.sh` | pack and install into the local store |
| `dev/bar-local.sh yu-bar remove` | uninstall |
