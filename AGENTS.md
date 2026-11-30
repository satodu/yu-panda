# AGENTS.md: yu-panda

Read this first. It tells an agent what this repo is, what it touches on the
machine, and how to work in it without breaking the desktop.

## What this project is

`yu-panda` is a personal customization layer for the **Ryoku** Linux desktop
(Arch + Hyprland + Quickshell). It holds the owner's own shell parts, kept apart
from Ryoku so they can be versioned, maintained and approved by the owner alone.
It is **not critical**: it is a hobby project built piece by piece.

Owner: Panda (GitHub `satodu`). Remote: `git@github.com:satodu/yu-panda.git`.
Local path: `/run/media/panda/panda/Projects/satodu/yu-panda`.

First piece: **docks** (the app strip on a screen edge), drawn from the art
concepts in the sibling repo `../art-concept`. Already here: a restyled
**notification card** and a `Notifs.qml` service overlay.

## What it touches on the machine

Nothing at runtime by itself. `install.sh` copies files into the Ryoku overlay:

`~/.config/ryoku/user_edits/quickshell/shell/`

and then runs `ryoku materialize` and `ryoku-shell reload`. Ryoku merges that
overlay over its shipped shell. Docks are installed differently (see
`docs/DOCKS.md`).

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

## Layout

```
yu-panda/
  AGENTS.md            this file (CLAUDE.md links here)
  README.md            human overview
  install.sh           copy parts into the Ryoku overlay, materialize, reload
  docks/<id>/          one folder per dock (Dock.qml, README.md, LICENSE, assets/)
  launchers/<id>/      app launchers (Main.qml, README.md); local install: dev/launcher-local.sh
  dev/                 local test helpers: dock-local.sh, fixtures/ (never installed by install.sh)
  app/                 Yu Settings: style, then that style's launcher, dock and top bar options (qs -p app/shell.qml)
  colorschemes/        one Ryoku colour scheme per concept (install: dev/scheme-local.sh)
  barstyles/<id>/      top bars; local install: dev/bar-local.sh
  notifications/       restyled card + STYLE.md; yu-card/ is its store item
  osds/<id>/           volume and brightness pill; local install: dev/osd-local.sh
  sidebars/<id>/       the Super+Escape panel; local install: dev/sidebar-local.sh
  store/               words and licence of each RyoStore item (docs/STORE.md)
  services/            service overlays (Notifs.qml)
  docs/                ARCHITECTURE, RYOKU-CONTEXT, DOCKS, ART-CONCEPT, WORKFLOW, ROADMAP
```

## Text and language

Parts follow the language set in Ryoku, live. English source strings are the
keys; `styles/i18n.js` translates, and each part keeps its own catalog with at
least `pt_BR` (`app/strings.js`, `launchers/yu-launcher/lib/strings.js`,
`docks/yu-dock/lib/strings.js`). Pass `I18n.lang` from `Ryoku.Ui.Singletons`.
Brand kanji and runes are never translated.
`node --test dev/app-i18n.test.mjs` fails when a used key is missing.

## Tests

```sh
node --test dev/app-i18n.test.mjs dev/launcher-lib.test.mjs
dev/app-e2e.sh          # Yu Settings, every page, style and language
dev/launcher-e2e.sh     # launcher keys, options and language
dev/dock-e2e.sh         # dock and its launcher button on all four edges
dev/dock-prefs-e2e.sh   # dock settings
dev/bar-e2e.sh          # top bar, panels, power, calendar and phone
dev/notification-e2e.sh # the notification store item
dev/osd-e2e.sh          # the volume and brightness pill
dev/sidebar-e2e.sh      # the Super+Escape menu
dev/store-check.sh      # the store's own checks, on a temporary copy
```

All run off screen against temporary settings.

## Where to read next

| Need | File |
| --- | --- |
| How the pieces fit and what each file does | `docs/ARCHITECTURE.md` |
| Ryoku facts an agent must know (overlay, materialize, commands) | `docs/RYOKU-CONTEXT.md` |
| Building and testing a dock | `docs/DOCKS.md` |
| The art concepts that drive the look | `docs/ART-CONCEPT.md` |
| Edit, test, reload, undo loop | `docs/WORKFLOW.md` |
| What is done and what is next | `docs/ROADMAP.md` |
| RyoStore items, checks and what is left | `docs/STORE.md` |
| The notification card spec and reapply steps | `notifications/STYLE.md` |

## Machine vault

This machine keeps a maintained map at `~/.local/share/ryoku/rashin/`. Read its
`AGENTS.md` and `desktop.md` before guessing a path. Answer "how do I" desktop
questions GUI-first (Ryoku Hub page / Settings) before naming a command.

## Open questions (ask the owner, do not guess)

- Which art concept (Oriental Brutalismo, Galdr, Shizuka) drives the first dock.
- (Decided) The repo licence is GPL-3.0-or-later; see `LICENSE` and `NOTICE`.
