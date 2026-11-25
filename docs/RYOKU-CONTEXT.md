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

## New files in the overlay

Question: can a new singleton such as `services/YuStyle.qml`, which has no
shipped counterpart, be loaded through the overlay? Answer: yes, but only if it
is registered in a `qmldir`. A bare file in the overlay is copied but never
becomes a singleton.

What was checked:

- `ryoku materialize` copies overlay files into `~/.config/quickshell/shell/`
  by relative path. A user-only file is copied too: `WindowRounding.js` has no
  shipped counterpart and is present in the materialized
  `modules/notifications/`, where `NotificationCard.qml` imports it with
  `import "WindowRounding.js" as WindowRounding`.
- The shipped shell registers its singletons by hand. `shell.qml` does
  `import shell.services`, and `services/qmldir` starts with
  `module shell.services` followed by lines such as
  `singleton Notifs Notifs.qml`. There is also a `Commons/qmldir` and an
  `Ui/qmldir`. A file in `services/` that is not listed there is not visible
  as `YuStyle` to the rest of the shell.
- Isolated Qt 6 test (scratch directory, not the overlay, run with
  `/usr/lib/qt6/bin/qml`; plain `qml` is Qt 5 on this machine). A file with
  `pragma Singleton` in a folder imported as `import "svc"` failed to load when
  the folder had no `qmldir`. With a one line `qmldir`
  (`singleton YuStyle YuStyle.qml`) it loaded and returned its value. So
  `pragma Singleton` alone is not enough.

Recipes, from safest to riskiest:

1. Put new files in a new folder of their own, for example
   `styles/` in the overlay, with its own `qmldir` listing the singletons
   (`singleton YuStyle YuStyle.qml`). Import it by relative path from the
   file that needs it (`import "../styles"`). No shipped file is replaced, so
   `ryoku update` cannot clash. This is the preferred way for `YuStyle`.
2. Avoid a singleton: a plain component or a `.pragma library` JS file, imported
   by relative path as `WindowRounding.js` is. No `qmldir` needed for JS files
   or for a component used from the same folder.
3. Register in the shipped `services/qmldir`: copy it to the overlay as
   `services/qmldir`, add the `singleton` line, run `ryoku materialize`.
   An overlay file replaces the shipped one whole, so from then on the overlay
   qmldir hides any singleton that Ryoku adds in later updates. Avoid it, or
   re-diff against the shipped qmldir after every `ryoku update`.

Unverified: the recipes were not run against the live shell (no change to the
real overlay, no `ryoku-shell reload`). The relative import of a new overlay
folder from a shipped file was tested only in the isolated test, not inside
Quickshell. Note for future work: `ryoku materialize --help` does not print
help, it runs a real materialize (harmless, idempotent, but it rewrites
`~/.config`).

## Storing a setting

Goal: keep the active style id (and other yu-panda settings) so it survives
`ryoku update`. Checked on the owner's machine with `ryoku owner`, the vault's
`ownership.md` and the shipped `Config.qml`.

Mechanisms ruled out:

- A key in `~/.config/ryoku/shell.json`. The shell daemon is its sole writer
  and the schema is closed: `Config.qml` declares every key in a
  `JsonAdapter`, and the daemon answers `unknown setting` for any other path.
  Writes go through the daemon socket (`settings.patch`), and an unknown key
  such as `yuStyle` has no place to land. Do not hand edit the file.
- Any other file under `~/.config/ryoku/` (`plugins.json`, `theme.json`,
  `desktop.json`, ...). `ryoku owner` classes every JSON there as a Ryoku tool
  store with its own writer, including a name that does not exist yet
  (`ryoku/yu-panda.json` reports `class: store`). Do not add to them.
- A Hub page extension point. Hub pages ship in `/usr/share/ryoku/config/quickshell/hub/`,
  which cannot be forked, and none of the docs describe a user-added page.
  Plugin settings (`pluginApi.saveSetting`, stored in `plugins.json`) only
  exist for a bar plugin, which a style switch is not.

Recommended: one JSON file of our own, `~/.config/yu-panda/style.json`.

- `ryoku owner ~/.config/yu-panda/style.json` reports `class: user`, writer
  "you, or another app", "Ryoku does not manage it". Ryoku ships nothing at
  that path, so `ryoku update` and `ryoku materialize` have no copy to
  re-lay over it. The vault's rule for user-owned files is that they survive
  updates.
- It stays outside the overlay, so it is not a shell file to be forked, and it
  is outside the Ryoku stores, so no Ryoku writer competes with ours.
- `~/.local/state/ryoku/yu-panda/` also reports unmanaged, but state
  directories are the wrong home for a choice the user made on purpose.

Schema, kept minimal and versionless until needed:

```json
{ "style": "galdr" }
```

Valid values are the three ids from the style contract in `docs/TASKS.md`.
Readers must fall back to a default (`oriental-brutalismo`) when the file or key
is missing or the id is unknown.

Read from a shell:

```sh
jq -r '.style // "oriental-brutalismo"' ~/.config/yu-panda/style.json 2>/dev/null \
  || echo oriental-brutalismo
```

Write from a shell (creates the folder, replaces the file atomically so a
reader never sees a half-written file):

```sh
mkdir -p ~/.config/yu-panda
f=~/.config/yu-panda/style.json
jq -n --arg id galdr '{style:$id}' > "$f.tmp" && mv "$f.tmp" "$f"
```

Read from QML (inside a Quickshell singleton such as a future
`services/YuStyle.qml`; `watchChanges` makes a write from a shell or from
another shell surface reach the running shell without a reload):

```qml
import Quickshell
import Quickshell.Io

FileView {
    id: file
    path: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config"))
          + "/yu-panda/style.json"
    watchChanges: true
    onFileChanged: reload()
    JsonAdapter {
        id: adapter
        property string style: "oriental-brutalismo"
    }
}
```

This is the same pattern `Config.qml` uses for `shell.json`. Read the value as
`adapter.style` and map it to a `styles/<id>/Style.qml` with a
default branch for unknown ids.

Write from QML: set `adapter.style = "galdr"` then call `file.writeAdapter()`.
Make sure the folder exists first; `FileView` does not create parents. Do that
once at startup with a `Process` running `["mkdir", "-p", dir]`, or let the
shell installer (`install.sh`) create `~/.config/yu-panda/` and seed the file.
Do not write from several places at once: only the style switcher writes.

Verified: the ownership classes above, the closed `shell.json` schema (the
`settings.patch` path and the `unknown setting` error in the shipped binary and
`Config.qml`), and the shell read and write recipes, run against a scratch
file. Not verified: the QML `FileView` snippet was not loaded into the live
shell, and no real setting or file under `~/.config` was created or changed.
`ryoku doctor --check` (read only) reported 3 issues; they were not examined
for yu-panda paths. Re-check with
`ryoku owner ~/.config/yu-panda/style.json` after a major Ryoku update.
