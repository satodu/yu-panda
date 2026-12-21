# AGENTS.md: yu-panda

Read this first. It tells an agent what this repo is, what it touches on the
machine, and how to work in it without breaking the desktop.

## What this project is

`yu-panda` is a personal customization layer for the **Ryoku** Linux desktop
(Arch + Hyprland + Quickshell). It is a **Ryoku 2 store item**: the repo itself
is the item, and its `package/` folder holds the whole package. The owner's
parts are kept apart from Ryoku so they can be versioned, maintained and
approved by the owner alone. It is **not critical**: it is a hobby project built
piece by piece.

Owner: Panda (GitHub `satodu`). Remote: `git@github.com:satodu/yu-panda.git`.
Local path: `/run/media/panda/panda/Projects/satodu/yu-panda`.

The item is **yu-panda** ("One hand-drawn look in three styles"). It has eight
components, each one a folder under `package/qml/components/<kind>/<id>/`:

| Kind | Component | What it is |
| --- | --- | --- |
| bar | `yu-bar` | Top bar with hover panels, power menu, calendar, KDE Connect. Also holds Yu Settings (`app/`). |
| dock | `yu-dock` | The app strip on a screen edge. |
| launcher | `yu-launcher` | App launcher. |
| osd | `yu-osd` | Volume and brightness pill. |
| clipboard | `yu-clipboard` | Clipboard panel. |
| notification | `yu-card` | Restyled notification card. |
| sidebar | `yu-menu` | The Super+Escape panel. |
| powerMenu | `yu-power` | Lock, log out, suspend, restart and shut down on one slip. |

Every component draws in the four styles: **Oriental Brutalismo**, **Galdr**,
**Shizuka** and **Adwaita**. Four matching colour schemes sit in
`package/data/colorschemes/`.

## What it touches on the machine

Nothing runs from the repo itself. Packaging is local only:

- `dev/package-local.sh install` runs `ryostore test package` on this machine.
  It installs the item and selects nothing. `dev/package-local.sh remove`
  uninstalls it.
- `dev/package-local.sh check` (the default) checks the shared copies and runs
  `ryostore test package --check`. It changes nothing on the machine.
- Nothing is published. No push, no RyoStore submission.
- Yu Settings writes its options to `~/.config/yu-panda/`: `style.json`,
  `app.json`, `launcher.json`, `dock.json` and `bar.json`.

## Hard rules

- **Never** edit `/usr/share/ryoku/` or `~/.config/quickshell/`. They are
  overwritten on every `ryoku update` / `ryoku materialize`.
- Do not hardcode colours. Use the `Theme` / `Tokens` singletons so the parts
  follow the user's colour scheme.
- Do not push, publish to RyoStore, or run `ryoku plugin share` unless the owner
  asks. A RyoStore submission opens a public PR.
- No AI attribution anywhere in commits, PRs, issues or docs: no
  `Co-Authored-By`, no "Generated with" footers. The author is the owner.
- Commit messages: Conventional Commits (`feat:`, `fix:`, `docs:`, `chore:`).
- Run `ryoku owner <path>` before editing any file under `~/.config` to learn
  where the change belongs.

## Shared code: edit the source, never the copy

A v2 component may only import inside its own folder. So shared code has one
source, and its copies inside each component are generated and tracked in git.

- Sources (edit these only): `package/qml/components/bar/yu-bar/{styles,Look.qml,parts,lib}`,
  `package/qml/components/launcher/yu-launcher/{lib,Look.qml,assets,parts}`,
  the dock parts in `package/qml/components/dock/yu-dock`,
  `package/data/colorschemes`, and `package/qml/components/bar/yu-bar/app/terminal-dark`.
- Copies (generated, never edit): `styles/`, `shared/`, `app/launcherlib`,
  `app/dockparts`, `app/colorschemes` and similar folders inside each component.
- After editing a source, run `dev/sync-shared.sh`. `dev/sync-shared.sh --check`
  fails when a copy has drifted.

## Layout

```
yu-panda/
  AGENTS.md              this file (CLAUDE.md links here)
  README.md              human overview
  LICENSE, NOTICE        GPL-3.0-or-later and third-party notices
  yu.sh                  small entry script
  package/               the Ryoku 2 item
    item.toml            id, version, provides, requires
    README.md, LICENSE, NOTICE, preview.webp
    data/colorschemes/   yu-galdr, yu-oriental-brutalismo, yu-shizuka, yu-adwaita
    qml/components/
      bar/yu-bar/        Main.qml, Look.qml, parts/, lib/, styles/, app/ (Yu Settings)
      dock/yu-dock/      Main.qml, parts, styles/, lib/, assets/
      launcher/yu-launcher/
      osd/yu-osd/
      clipboard/yu-clipboard/
      notification/yu-card/
      sidebar/yu-menu/
      powerMenu/yu-power/
                         each has Main.qml and component.toml
  dev/                   local helpers and tests (never part of the item)
    package-local.sh     check | sync | install | remove
    sync-shared.sh       writes or checks the shared copies
    *-e2e.sh, *-e2e.qml  off-screen end-to-end drivers
    *.test.mjs           node tests
    *-preview.sh         render a component for a look
  design/                design files
  docs/                  ARCHITECTURE, ROADMAP, WORKFLOW, DOCKS, RYOKU-CONTEXT,
                         ART-CONCEPT, STYLE-notifications, colorschemes-README,
                         components/<id>.md (one per component), styles/
```

## Text and language

Parts follow the language set in Ryoku, live. English source strings are the
keys; `styles/i18n.js` translates, and each part keeps its own catalog with at
least `pt_BR`. The catalogs are `package/qml/components/bar/yu-bar/app/strings.js`,
`package/qml/components/launcher/yu-launcher/lib/strings.js` and
`package/qml/components/dock/yu-dock/lib/strings.js`. Pass `I18n.lang` from
`Ryoku.Ui.Singletons`. Brand kanji and runes are never translated.
`node --test dev/app-i18n.test.mjs` fails when a used key is missing.

## Tests

```sh
node --test dev/app-i18n.test.mjs dev/launcher-lib.test.mjs dev/bar-lib.test.mjs
dev/package-local.sh check     # shared copies in step, ryostore package check
dev/app-e2e.sh          # Yu Settings, every page, style and language
dev/launcher-e2e.sh     # launcher keys, options and language
dev/dock-e2e.sh         # dock and its launcher button on all four edges
dev/dock-prefs-e2e.sh   # dock settings
dev/bar-e2e.sh          # top bar, panels, power, calendar and phone
dev/notification-e2e.sh # the notification card
dev/osd-e2e.sh          # the volume and brightness pill
dev/sidebar-e2e.sh      # the Super+Escape menu
dev/power-e2e.sh        # the power slip, with stubs for the session actions
```

The e2e scripts copy one component to a temp dir and rename its `Main.qml` to
the name their driver uses (`Scene`, `Dock`, `Osd`, `Sidebar`, `Card`). They run
off screen against temporary settings.

Known failures that predate the restructure (not caused by it; do not chase them
as new regressions):

- `dock-e2e`: "the name tag follows the language" and "the music card too".
- `launcher-e2e`: "a language change applies live".
- `app-e2e`: the language checks.
- `bar-lib`: "the shell has every service member the backend uses" (`BluetoothPower.scanning`).

## Where to read next

| Need | File |
| --- | --- |
| How the pieces fit and what each file does | `docs/ARCHITECTURE.md` |
| Ryoku facts an agent must know | `docs/RYOKU-CONTEXT.md` |
| Building and testing a dock | `docs/DOCKS.md` |
| Each component's README | `docs/components/<id>.md` |
| Style notes (Galdr, Oriental Brutalismo, Shizuka) | `docs/styles/` |
| Colour scheme notes | `docs/colorschemes-README.md` |
| The art concepts that drive the look | `docs/ART-CONCEPT.md` |
| Edit, test, install, undo loop | `docs/WORKFLOW.md` |
| What is done and what is next | `docs/ROADMAP.md` |
| The notification card spec and reapply steps | `docs/STYLE-notifications.md` |

## Machine vault

This machine keeps a maintained map at `~/.local/share/ryoku/rashin/`. Read its
`AGENTS.md` and `desktop.md` before guessing a path. Answer "how do I" desktop
questions GUI-first (Ryoku Hub page / Settings) before naming a command.

## Open questions (ask the owner, do not guess)

- Which art concept (Oriental Brutalismo, Galdr, Shizuka) drives the first dock.
- (Decided) The repo licence is GPL-3.0-or-later; see `LICENSE` and `NOTICE`.
