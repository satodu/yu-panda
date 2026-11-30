# Tasks

Work plan for the three-style shell (Oriental Brutalismo, Galdr, Shizuka).
Each task is written to be handed to one agent. Read `AGENTS.md`,
`docs/ARCHITECTURE.md` and `docs/RYOKU-CONTEXT.md` first.

## Rules for every task

- Touch only the files listed under "Owns". If you need a change elsewhere,
  stop and report it instead of editing.
- No hardcoded colours. Colours come from `Theme` / `Tokens`. A style changes
  shape, type and motion; the colour scheme stays the user's.
- Never edit `/usr/share/ryoku/` or `~/.config/quickshell/`.
- Do not commit, push, publish to RyoStore or run `ryoku plugin share`.
  Leave changes in the working tree for the owner to review.
- Run `ryoku owner <path>` before touching any file under `~/.config`.
- Finish with a short report: files changed, how you checked it, open issues.

## Style contract (shared interface)

Every style is one QML file, `styles/<id>/Style.qml`, exposing exactly these
properties. Parallel tasks depend on these names, so do not rename or add any
without asking. (Stage 1 of the visual-identity pass added the six shape and
motion rows at the end.) Values are numbers or strings, never colours.

| Property | Type | Meaning |
| --- | --- | --- |
| `id` | string | `oriental-brutalismo`, `galdr` or `shizuka` |
| `name` | string | display name |
| `radius` | int | large corner radius (plank, cards) |
| `radiusSmall` | int | small corner radius (tiles, pills) |
| `borderWidth` | int | outline width, 0 for none |
| `shadowLevel` | int | 0 none, 1 soft, 2 hard offset |
| `padding` | int | base inner padding |
| `gap` | int | base spacing between items |
| `iconScale` | real | multiplier on the shared icon size |
| `fontFamily` | string | primary family, with fallback handled by the caller |
| `displayFamily` | string | family for titles and big numbers, fallback handled by the caller |
| `monoFamily` | string | family for small meta text, fallback handled by the caller |
| `fontWeight` | int | default weight |
| `letterSpacing` | real | px |
| `uppercaseLabels` | bool | labels and tags in capitals |
| `motionScale` | real | multiplier on `Tokens.dur(ms)`, 0 means no motion |
| `accentRole` | string | Material scheme key (for `Tokens.role()`) used as the accent, e.g. `primary` |
| `surfaceRole` | string | Material scheme key (for `Tokens.role()`) used for surfaces, e.g. `surface` |
| `indicator` | string | active-app marker: `bar`, `dot`, `nail` or `ink` |
| `shape` | string | outline character: `rect` (square or `radius` corners), `chamfer` (straight 45-degree cuts, ignores `radius`), `ink` (irregular brush-like edge, see `edgeRoughness`) |
| `chamferSize` | int | cut length in px along each edge; 0 when `shape` is not `chamfer` |
| `chamferCorners` | string | which corners are cut: `all` or `diagonal` (top right and bottom left only); ignored unless `shape` is `chamfer` |
| `edgeRoughness` | real | 0..1 irregularity of the edge for `shape` `ink`; 0 means a clean edge |
| `motionKind` | string | entrance and state-change character: `cut` (hard mask wipe, no fade), `settle` (slow blur to sharp with a small slide), `bloom` (grow outward from a point); `facet`: 45-degree wipe plus one light bar |
| `glow` | real | 0..1 accent glow strength drawn with the accent role at low alpha; 0 means none |
| `decor` | string | space-separated decoration tokens drawn static under the text, `""` none: `hanko` (red seal, needs `decorGlyphs`), `halftone` (equal-dot matrix), `marks` (corner registration crosses), `ink` (secondary-colour wash, sumi spatter, ghost glyphs), `brackets` (corner targeting brackets), `ruler` (14-tick top ruler), `runes` (rune tag, needs `decorGlyphs`) |
| `secondaryRole` | string | Material scheme key (for `Tokens.role()`) for the secondary decoration colour (ink wash, dots, marks), e.g. `secondary` |
| `decorGlyphs` | string | CJK characters used by `hanko` (two, alternating 2x2) and `ink` (ghost glyphs, first big, second small); `""` none |

Colour decision (owner, 2026-11-25): no style has its own primary colour. All
three use the colour scheme the user has active (matugen when the theme is
"Wallpaper"), read through `Theme` / `Tokens`. The concept primaries
(`#A31C1B`, `#8FF3FF`, `#A8473A`) are design intent only: use them for
previews and docs, never in a style file. Each style's `accentRole` and
`surfaceRole` pick which scheme roles carry that style's accent and surfaces.
Tinted black and white from the concepts map to the scheme's surface roles,
not to fixed values.

Source for the numbers: `../art-concept/<concept>/tokens/tokens.json` and the
concept's master reference. Summary in `docs/ART-CONCEPT.md`.

---

## Wave 0: facts to verify (run in parallel, read-only except notes)

### T0.1 Overlay singleton registration

Find out how a new singleton (for example `services/YuStyle.qml`) gets loaded
through the overlay at `~/.config/ryoku/user_edits/quickshell/shell/`. Does it
need a `qmldir` entry, and where? Does a new file with no shipped counterpart
work at all?

- Owns: `docs/RYOKU-CONTEXT.md` (add a section "New files in the overlay").
- Read: the `ryoku` skill, `~/.local/share/ryoku/rashin/`, the shipped shell.
- Done when: the doc states a tested recipe, or states that it does not work
  and names the alternative.

### T0.2 Local install path for a private dock

Test the open step in `docs/DOCKS.md` ("Dev loop", step 2). Can a dock placed
in `~/.local/share/ryoku/docks/<id>/` be picked in Edit desktop -> Dock without
the store?

- Owns: `docs/DOCKS.md` (replace the "unverified" note with the result).
- Done when: the result and exact commands are recorded. Remove any test dock
  you installed.

### T0.3 Where per-user settings live

Find the supported place for a custom setting (the active style id) that
survives `ryoku update`. Candidates: a Ryoku config key, a file under
`~/.config/ryoku/`, or a Hub page extension point.

- Owns: `docs/RYOKU-CONTEXT.md` (add a section "Storing a setting").
- Done when: one recommended mechanism is named with read and write examples.

---

## Wave 1: foundation (run in parallel after Wave 0)

### T1.1 Oriental Brutalismo style

- Owns: `styles/oriental-brutalismo/Style.qml`, `styles/oriental-brutalismo/NOTES.md`.
- Source: `../art-concept/oriental-brutalismo/tokens/tokens.json`, `ORIENTAL BRUTALISMO.md`, `MANUAL.md`.
- Dark, editorial, dry: hard corners, visible borders, hard offset shadows,
  capital labels, minimal motion.
- Done when: every contract property has a value; `NOTES.md` maps each value to
  its source token with the file and key.

### T1.2 Galdr style

- Owns: `styles/galdr/Style.qml`, `styles/galdr/NOTES.md`.
- Source: `../art-concept/galdr/tokens/tokens.json`, `GALDR.md`, `MANUAL.md`.
- Primitive Nordic cyberpunk, minimal: thin lines, angular, restrained glow
  expressed through accent use only.
- Done when: same as T1.1.

### T1.3 Shizuka style

- Owns: `styles/shizuka/Style.qml`, `styles/shizuka/NOTES.md`.
- Source: `../art-concept/shizuka/tokens/tokens.json`, `SHIZUKA.md`, `MANUAL.md`.
- Aged paper, ink, calm: soft or irregular corners, no shadow, slow motion,
  ink-style indicator.
- Done when: same as T1.1.

### T1.4 Style selector service

- Depends on: T0.1, T0.3.
- Owns: `styles/YuStyle.qml`, `styles/qmldir`, `styles/StyleLoader.qml`.
- Findings from Wave 0 (see `docs/RYOKU-CONTEXT.md`): a new singleton needs a
  `qmldir`, so keep it in the new `styles/` folder with its own `qmldir`. Store
  the setting in `~/.config/yu-panda/style.json` as `{"style":"<id>"}`.
- A singleton exposing `current` (a style object matching the contract) and
  `setStyle(id)`. It reads and writes the setting using the mechanism from
  T0.3, defaults to `oriental-brutalismo`, falls back to it for an unknown id,
  and updates live without a shell restart.
- Done when: switching the id at runtime changes `YuStyle.current.*` and every
  binding that reads it.

### T1.5 install.sh support for styles and new services

- Depends on: T0.1.
- Owns: `install.sh`.
- Copy `styles/` and the new services into the overlay, keep the script
  idempotent, keep `ryoku materialize` and `ryoku-shell reload` at the end,
  and print what it copied.
- Done when: running it twice gives the same result and `bash -n install.sh`
  passes. Do not run it against the real overlay; use a dry-run flag or a temp
  target and report the diff.

---

## Wave 2: parts (run in parallel after Wave 1)

### T2.1 Notification card follows the style

- Depends on: T1.1 to T1.4.
- Owns: `notifications/NotificationCard.qml`, `notifications/STYLE.md`.
- Replace fixed radius, padding, border and countdown values with
  `YuStyle.current.*`. Keep the shipped API listed in `docs/ARCHITECTURE.md`.
- Done when: all three styles render a visibly different card, the API is
  unchanged, and `STYLE.md` documents the mapping.

### T2.2 Dock: Oriental Brutalismo

- Depends on: T0.2, T1.1, T1.4.
- Owns: `docks/oriental-brutalismo/` (`Dock.qml`, helpers, `README.md`).
- Follow the contract in `docs/DOCKS.md`: plank, icons from `Dock`, active
  indicator, hover tag, all four edges, auto-hide, magnification, fullscreen
  stand-aside, input mask, `stageEditing`.
- Done when: the `docs/DOCKS.md` checklist passes except the screenshot, and
  `shell.log` shows no load error.

### T2.3 Dock: Galdr

- Same as T2.2. Owns: `docks/galdr/`. Depends on T1.2.

### T2.4 Dock: Shizuka

- Same as T2.2. Owns: `docks/shizuka/`. Depends on T1.3.

> A single dock that reads `YuStyle.current` could replace T2.2 to T2.4. Ask the
> owner before choosing: one dock with three looks is less code, three docks
> match the store model.

### T2.5 Settings page

- Depends on: T0.3, T1.4.
- Owns: `settings/StylePage.qml`, `settings/README.md`.
- A page with a picker for the three styles and a live preview of each. Name
  the Hub page, picker or QS Bar Settings entry it lives in, per the Ryoku
  GUI-first rule.
- Done when: choosing a style applies it immediately and survives a shell
  reload.

---

## Wave 3: integration (sequential)

### T3.1 Cross-check

- Owns: `docs/ROADMAP.md`, `docs/ARCHITECTURE.md`.
- Install everything on a scratch overlay or the real one only if the owner
  approves. Check each style across card and dock, four edges, icon sizes 32 to
  64, a colour scheme change, reduced motion.
- Done when: the roadmap lists what is done, and the architecture table covers
  every new path.

### T3.2 Screenshots and READMEs

- Owns: `docks/*/assets/preview.webp`, `docks/*/README.md`, `README.md`.
- Real screenshots of each style. No licence file: it is still undecided.

---

## Dependency order

```
Wave 0: T0.1  T0.2  T0.3                (parallel)
Wave 1: T1.1  T1.2  T1.3  T1.4  T1.5    (parallel; T1.4 needs T0.1+T0.3, T1.5 needs T0.1)
Wave 2: T2.1  T2.2  T2.3  T2.4  T2.5    (parallel)
Wave 3: T3.1 then T3.2
```

T1.1 to T1.3 can start right away because they need only the contract above,
not Wave 0.

## Open decisions for the owner

- First style to finish end to end (suggested: Oriental Brutalismo).
- One dock reading the style, or one dock per style (see T2.4 note).
- Repo licence.
