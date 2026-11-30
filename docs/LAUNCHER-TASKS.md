# App launcher tasks

Work plan for `yu-launcher`: one launcher, two layouts (centred and fullscreen),
three styles. Each task is written to be handed to one agent. The task rules and
the style contract in `docs/TASKS.md` apply here too.

Design source: `design/app-launcher.figcraft`, previews in `design/previews/`
(12 screens: 3 styles x 2 layouts x idle and search). `app-launcher-v1.figcraft`
is the earlier version without widgets.

## Status (2026-11-27)

Waves 0 to 4, L5.1 and L5.3 are written and installed locally as `yu-launcher`.
D1 became one launcher with a `mode` setting; file search is in.

Checked: `node --test dev/launcher-lib.test.mjs`; `dev/launcher-e2e.sh` (keys
driving the real `Main.qml` wiring: search, selection, open, close, reopen); off-screen renders of the 12
screens with `dev/launcher-preview.sh`; the installed copy loads on Wayland.

Not checked: opening with Super+Space on the live shell, clicking, a real app launch,
player buttons, a connected Bluetooth device, a second monitor, screens smaller
than 1920 x 1080.

Left for later (store): `assets/preview.webp`, `LICENSE`, the security screen,
the live `AUTHORING.md` checklist (L5.2, L5.4).

## Verified facts (2026-11-27)

- A launcher is a RyoStore product. No shipped shell file is replaced. Contract
  and checklist: `../ryostore/launchers/AUTHORING.md`; start from
  `../ryostore/launchers/template/`.
- The root object of `Main.qml` provides `shown`, `show(monitor)` and `hide()`.
- The user picks it in Settings -> App Launcher. Installing does not switch.
- The folder runs from its own copy: relative imports cannot leave it, so
  `styles/` must be copied in at pack time, as `dev/dock-local.sh` does.
- `shell.services` has `AppLaunch`, `Icons`, `Media`, `Weather`, `Audio`.
- `Quickshell.Bluetooth` gives connected devices and battery (see the shipped
  `modules/launcher/variants/main/BtConnections.qml`).
- The shipped launcher's file search provider is internal to the shipped
  launcher. A store launcher needs its own.

Not verified: that `Weather`, `Media` and Bluetooth work from an installed store
launcher, and that the security screen accepts those imports. L0.2 checks this.

## Decisions to confirm before starting

| # | Question | Default used below |
| --- | --- | --- |
| D1 | One launcher with a layout setting, or two launchers? | One, `mode` setting |
| D2 | File search in the first version? | No, apps and web search first (L5.3 adds files) |
| D3 | Add `displayFamily` and `monoFamily` to the style contract? | Yes |
| D4 | May the placeholder art from `art-concept` be committed here? | Not committed until confirmed |

## Wave 0: skeleton and proof (blocks everything)

### L0.1 Scaffold and local install loop

- Owns: `launchers/yu-launcher/`, `dev/launcher-local.sh`.
- Do: copy the template, add the script (copy `styles/`, add the registry row,
  pack, install).
- Done when: after picking it in Settings, Super+Space opens it on the focused
  output; Escape, a click outside and launching an app close it.

### L0.2 Data source spike

- Owns: `docs/LAUNCHER.md`.
- Do: from a throwaway build, read the player (title, artist, cover, position,
  play/pause), the weather (temperature, condition, city), the connected
  Bluetooth audio device (name, battery, is it the default sink). Run
  `tools/security-screen.py`.
- Done when: the doc lists the exact properties used and what is missing.
- Depends on: L0.1.

## Wave 1: logic, no visuals (parallel)

### L1.1 App search model

- Owns: `launchers/yu-launcher/lib/search.js`, its Node test, `AppModel.qml`.
- Do: list `DesktopEntries`, filter and rank, matched range for highlighting,
  categories with counts, usage frequency, launch through `AppLaunch`. Add the
  "search on the web" row.
- Done when: tests pass; typing "fi" returns ranked apps with match ranges.

### L1.2 Settings

- Owns: `Prefs.qml`, `lib/config.js`, its Node test.
- Do: read `~/.config/yu-panda/launcher.json` live:
  `{ "mode": "centered", "image": "", "weather": true, "media": true, "bluetooth": true }`.
  Check every value and fall back to the default.
- Done when: bad or missing JSON gives the defaults; edits apply live.

### L1.3 Look

- Owns: `Look.qml`, `styles/*/Style.qml`, the contract table in `docs/TASKS.md`.
- Do: derive sizes, colour roles, fonts with fallback and motion from the active
  style. Add the D3 properties. No hex values.
- Done when: switching style changes shape and type without a reload.

## Wave 2: shared parts (parallel, depend on wave 1 and L0.2)

| Id | Owns | Part | States to cover |
| --- | --- | --- | --- |
| L2.1 | `SearchField.qml`, `Categories.qml`, `Hints.qml` | search, filters, key hints | empty, typing |
| L2.2 | `ResultList.qml`, `ResultGrid.qml` | rows, tiles, selection, match highlight, keyboard and pointer | no results, long names, paging |
| L2.3 | `HeroCard.qml` | user image, veil, greeting, time, date, weather | no image, image fails to load, no weather |
| L2.4 | `NowPlayingCard.qml` | cover, title, artist, progress, previous, play/pause, next | no player, no cover, live stream without seek |
| L2.5 | `BluetoothCard.qml` | device name, audio active, battery | nothing connected, no battery, several devices |

Done when, for each: the part matches its preview in all three styles with a
fixture, and its states render. The "States to cover" column is not in the design
yet: use the quietest option (hide the card or show one line) and report it.

## Wave 3: layouts

### L3.1 Centred layout

- Owns: `Centered.qml`.
- Do: side column (hero, now playing, Bluetooth) plus search, categories, list
  and hints. Idle and search states. Fit a 1366x768 screen.
- Done when: Oriental Brutalismo matches both centred previews on the live shell.
- **Checkpoint: the owner approves it before L3.2 and wave 4.**

### L3.2 Fullscreen layout

- Owns: `Fullscreen.qml`.
- Do: header with search, category rail or tabs, grid, widget column on the
  right. In search, matching apps then web results.
- Done when: Oriental Brutalismo matches both fullscreen previews.

## Wave 4: style decoration (parallel, depends on wave 3)

| Id | Owns | Details |
| --- | --- | --- |
| L4.1 | `decor/Oriental*.qml` | hanko, halftone, crosses, hard shadow, `cut` motion |
| L4.2 | `decor/Galdr*.qml` | chamfers, brackets, runes, ruler, category rune rail, `facet` motion |
| L4.3 | `decor/Shizuka*.qml` | ink washes, ghost glyph, vertical text, one red mark, `settle` motion |

Done when: idle and search match the four previews of that style, and reduced
motion removes the animation.

## Wave 5: finishing

| Id | Owns | Task | Done when |
| --- | --- | --- | --- |
| L5.1 | `app/` | settings page: layout, image picker, widget toggles | changes apply live |
| L5.2 | `Preview.qml`, `settings.json`, `README.md`, `LICENSE`, `assets/` | store files and real screenshot | preview shows in Settings -> App Launcher |
| L5.3 | `FileModel.qml` | file results (only if D2 asks for it) | files appear under their own section, process is bounded |
| L5.4 | none (report only) | run the `AUTHORING.md` checklist on 3 styles x 2 layouts, two outputs | report lists failures |

## Order

```
L0.1 -> L0.2 -> wave 1 -> wave 2 -> L3.1 -> checkpoint -> L3.2 -> wave 4 -> wave 5
```
