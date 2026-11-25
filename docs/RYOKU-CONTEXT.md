# Ryoku context for agents

Facts verified on the owner's machine (Ryoku, Hyprland, Quickshell, CachyOS).

## Detect, never assume

The edition and compositor are named in `~/.local/share/ryoku/rashin/desktop.md`
and by `ryoku wm status`. The machine vault `~/.local/share/ryoku/rashin/` has
`AGENTS.md`, `desktop.md`, `ownership.md`, `user.md`, `logs.md`. Read them before
exploring.

## Where things live

| What | Path |
| --- | --- |
| Shipped shell (read only) | `/usr/share/ryoku/config/quickshell/shell/` |
| Materialized shell (generated, never edit) | `~/.config/quickshell/` |
| User overlay (what this repo feeds) | `~/.config/ryoku/user_edits/quickshell/shell/` |
| Installed store items | `~/.local/share/ryoku/{docks,notifications,plugins,...}/<id>/` |
| Store cache | `~/.cache/ryoku/ryostore/` |
| Shell log | `~/.local/state/ryoku/surfaces/shell.log` |
| Flags (DND etc.) | `~/.local/state/ryoku/flags.json` |
| Hyprland user config | `~/.config/hypr/user.lua` |

## Commands

| Command | Use |
| --- | --- |
| `ryoku owner <path>` | who owns a file and where a change belongs |
| `ryoku materialize` | rebuild `~/.config` from shipped files + overlay |
| `ryoku-shell reload` | reload Quickshell (may crash once; the daemon restarts it) |
| `ryoku reset <overlay-relative-path>` | drop an overlay file, back to shipped |
| `ryoku doctor` | report and repair drift |
| `ryostore catalog` | JSON of every store item (large) |
| `ryostore install <category> <id>` / `remove` / `search <category> <q>` | store items |
| `hyprctl layers` | confirm `ryoku-widgets` is present after a reload |
| `hyprctl configerrors` | Hyprland config errors |
| `qs log -c shell -f` | live shell log |
| `journalctl --user -u ryoku-shell --since "-1min"` | service log |

Settings GUI first: Hub is `Super+comma`. Overlays (OSD, notification card,
sidebar) live in Settings -> Overlays. Dock is chosen in Edit desktop -> Dock.

## RyoStore

- Repo: `github.com/ryoku-dev/ryostore`. The shell fetches catalogues from its
  `main`. Each top-level folder (`docks/`, `notifications/`, ...) has a
  `registry.json`. An item is invisible until listed.
- Files of an item live in that repo even when `upstream` points to the author's
  own repo (the Island card does this). Every submission and update is a PR
  reviewed by the Ryoku team.
- Contributors maintain their items. A submission is public; do not do it
  unless the owner asks.
- Test against a local copy of the store without publishing:
  `echo "file://$HOME/path/to/ryostore" > ~/.config/ryoku/ryostore-base`
  (remove the file to go back to the real catalogue).
- Tools in the store repo: `tools/pack-product.py <category>/<id>` (writes
  `manifest.json` and the registry hash), `tests/validate-catalogue.sh`,
  `tools/security-screen.py --root .`.

## Skill

The `ryoku` agent skill is linked at `~/.claude/skills/ryoku` (source
`/usr/share/ryoku/skills/ryoku`): `SKILL.md`, `gui.md`, `bar.md`, `wm.md`,
`plugins.md`, `build.md`, `feature.md`, `troubleshoot.md`. Read the matching
guide before changing the desktop.
