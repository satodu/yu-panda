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
  dev/                 local test helpers: dock-local.sh, fixtures/ (never installed by install.sh)
  app/                 small standalone picker for style and colours (qs -p app/shell.qml)
  colorschemes/        one Ryoku colour scheme per concept (install: dev/scheme-local.sh)
  notifications/       restyled card + STYLE.md (the spec and reapply guide)
  services/            service overlays (Notifs.qml)
  docs/                ARCHITECTURE, RYOKU-CONTEXT, DOCKS, ART-CONCEPT, WORKFLOW, ROADMAP
```

## Where to read next

| Need | File |
| --- | --- |
| How the pieces fit and what each file does | `docs/ARCHITECTURE.md` |
| Ryoku facts an agent must know (overlay, materialize, commands) | `docs/RYOKU-CONTEXT.md` |
| Building and testing a dock | `docs/DOCKS.md` |
| The art concepts that drive the look | `docs/ART-CONCEPT.md` |
| Edit, test, reload, undo loop | `docs/WORKFLOW.md` |
| What is done and what is next | `docs/ROADMAP.md` |
| The notification card spec and reapply steps | `notifications/STYLE.md` |

## Machine vault

This machine keeps a maintained map at `~/.local/share/ryoku/rashin/`. Read its
`AGENTS.md` and `desktop.md` before guessing a path. Answer "how do I" desktop
questions GUI-first (Ryoku Hub page / Settings) before naming a command.

## Open questions (ask the owner, do not guess)

- Which art concept (Oriental Brutalismo, Galdr, Shizuka) drives the first dock.
- The repo licence. None is set yet; do not add one without asking.
