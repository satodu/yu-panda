# Custom notification style (Ryoku)

> **For the AI:** this file describes a redesign of the Ryoku shell's notification
> card that the user wants to keep. If asked to "reapply" it, follow
> **How to reapply** below.

## Context

- System: Ryoku (Arch + Hyprland + Quickshell). The Hub has no page for the look of
  notifications, and a plugin can't do it (plugins can't replace shell parts, and
  the shell is the only notification server on D-Bus).
- The customization is a **fork** of the shipped card in the overlay
  `~/.config/ryoku/user_edits/`, which survives updates.
- **Never** edit `/usr/share/ryoku/` or `~/.config/quickshell/` directly (they are
  overwritten on every `ryoku update` / `ryoku materialize`).

## Files involved

| File | What it is |
|---|---|
| `~/.config/ryoku/user_edits/quickshell/shell/modules/notifications/NotificationCard.qml` | the restyled card (fork of the shipped one) |
| `~/.config/ryoku/user_edits/quickshell/shell/modules/notifications/WindowRounding.js` | window-rounding cache (user-only file, Ryoku doesn't ship it) |
| `~/.config/ryoku/user_edits/quickshell/shell/services/Notifs.qml` | notification service overlay (adds timer pause/resume on hover) |
| `~/.config/hypr/user.lua` | must **not** contain a blur layer rule for `ryoku-notifications` (removed on 2026-10-15) |
| `/usr/share/ryoku/config/quickshell/shell/modules/notifications/NotificationCard.qml` | Ryoku's **original** card (read-only, baseline for diffing) |

The same card is used by the popups (`NotificationPopups.qml`, layer namespace
`ryoku-notifications`) and by the history panel (`MenuNotifications.qml`).

## The style (spec, base look)

Sections below describe the base look; fixed numbers in them (14 px padding,
6 px spacing, window-rounding corners, 0 border, 2 px outline) are now supplied
by the active style, see the table above. Every colour comes from the `Theme` singleton (`import shell.services`), which
follows **matugen** while the theme is "Wallpaper". No hardcoded colours.

- **Background:** **one solid colour**, `Theme.surface` (alpha 1.0): the
  darkest surface role, the same one the rest of the shell (bar, popouts,
  panels) uses. **No accent gradient/wash** on top: the user wants a single flat
  colour. The image avatar's app badge ring also uses `Theme.surface`.
- **No blur:** the user found the frosted blur didn't match the rest of the
  system. There is no layer rule for `^ryoku-notifications$` in `user.lua`; do
  not add one back, and keep the card opaque (a translucent card without blur
  shows the windows behind it unblurred).
- **Spacing (roomier):** inner padding `pad` = **14px** × `us` (was
  `Theme.paddingMd` = 8); vertical spacing between header / summary / body /
  actions = **6px** × `us` (was `Theme.paddingSm` = 4). The avatar margin and the
  card height follow `pad`.
- **Corners:** follow Ryoku's window rounding = Hyprland `decoration:rounding`
  (set in the Hub, written to `hypr/settings.lua`), read with
  `hyprctl getoption decoration:rounding -j` and cached in `WindowRounding.js`
  (refreshed every 5 s). Defaults to 16 until the first read.
- **Border:** none (`border.width: 0`, removed 2026-11-25). The countdown outline
  below is kept.
- **Accent:** `Theme.primary`; `Theme.error` for **critical** urgency.
- **Left avatar (42px):**
  - if the notification has an `image` → rounded-cropped image (MultiEffect mask)
    plus a round app-icon badge at the bottom-right corner;
  - else the app icon (via `Icons.path`, trying `appIcon`, `desktopEntry`,
    lower-cased `appName`) on a tile in the accent colour at alpha 0.18;
  - else the Material icon `notifications` (`priority_high` when critical).
  - avatar radius = `min(size/2, rounding * 0.75)`.
- **Header:** app name in the accent colour (DemiBold, letter-spacing 0.3), time in
  `onSurfaceVariant` at 0.8 opacity, round buttons (open / expand / close); the
  close hover uses `Theme.error`.
- **Summary:** `onSurface`, bold, `Theme.fontMd`. **Body:** `onSurfaceVariant`,
  clamped to 2 lines in the compact popup, expands with the chevron.
- **Actions:** side-by-side pills of equal width; the first in
  `secondaryContainer`/`onSecondaryContainer`, the rest `onSurface` at alpha 0.08;
  hover → accent with `onPrimary` (or `onError`).
- **Countdown outline:** 2px stroke in the accent colour (alpha 0.9) tracing the
  rounded border and draining over the popup lifespan (the original used a
  hardcoded orange, `Theme.flameGlow`).
- **Pause on hover:** hovering the cursor over the notification card pauses both
  the visual countdown outline and the popup dismissal timer in `Notifs`; when
  the cursor leaves, both smoothly resume.
- **Behaviour/API identical to the original:** properties `notif`, `compact`,
  `expanded`, `unifiedFrame`, `us`, `lifespanMs`, signal `actionInvoked()`,
  function `n()`; with `unifiedFrame: true` the card has no background, border or
  countdown.

## Style-driven card (2026-11-25)

The card reads `YuStyle.current` (`import "../../styles"`: the overlay copy of
`styles/` sits at `shell/styles/`, next to `shell/modules/`). Colours still
come from `Theme`, plus `YuStyle.accent`, `YuStyle.surface` and
`YuStyle.colorFor("outline")`. No hex anywhere. If `YuStyle.current` is
null the card falls back to fixed shape numbers and `Theme` colours. A file
that fails to import (missing `styles/` folder or `qmldir`) cannot be caught in
QML: the card then fails to load, so install `styles/` before the card.

| Style value | Card use |
|---|---|
| `radius` | card corners (0 when `unifiedFrame`) |
| `radiusSmall` | avatar, badge, header buttons, action buttons (capped at half the size, so large values become circles/pills) |
| `borderWidth` | card outline and action-button outline; colour `outline`, `Theme.error` when critical; 0 when `unifiedFrame` |
| `shadowLevel` | 0 none; 1 faint 2px drop; 2 hard 4px offset block in the accent colour at 0.45 |
| `padding` | inner padding = padding / 2 |
| `gap` | spacing: column = gap / 2 x 0.75, action row = gap / 2 |
| `iconScale` | avatar size (42 px base) |
| `fontFamily` | all text (falls back to `Theme.fontPrimary` if empty) |
| `fontWeight` | body and time; app name and action labels +100; summary +200 (max 900) |
| `letterSpacing` | app name and action labels |
| `uppercaseLabels` | app name and action labels in capitals |
| `motionScale` | multiplies `Motion.rowReveal/rowFade/chevronRotate`; 0 = no motion |
| `accentRole` / `surfaceRole` | through `YuStyle.accent` / `YuStyle.surface` |
| `indicator` | `bar`: straight rule on the bottom edge draining left to right, thickness borderWidth + 2 (shadow) or + 1; anything else: the rounded outline trace, same thickness rule |

Result: Oriental Brutalismo = 4 px corners, 1 px border, hard shadow, 3 px
bottom bar, capitals, fast motion. Galdr = square, 1 px border, 2 px bar,
capitals, wide tracking. Shizuka = 40 px corners (round avatar, pills), light
weight, wide tracking, 2 px ink outline trace, slow motion.

## How to reapply

1. **Diff against the current original** (Ryoku may have changed the card):
   `diff /usr/share/ryoku/config/quickshell/shell/modules/notifications/NotificationCard.qml <fork>`.
   If the original gained new properties, signals, imports or behaviour, port them
   into the fork while keeping the style above. If it moved or was renamed, find it
   (`rg -l "NotificationCard" ~/.config/quickshell/shell`).
2. **Recreate the files** if missing: copy `notifications/NotificationCard.qml`
   (adjusted per step 1) to the overlay `modules/notifications/`, and make sure
   `styles/` (with `qmldir`) is in the overlay as `shell/styles/` (`install.sh`
   does both).
3. **Make sure there is no blur:** `rg -n "ryoku-notifications" ~/.config/hypr/user.lua`
   must find nothing. If a blur rule is there, remove it and run
   `hyprctl reload` + `hyprctl configerrors`.
4. **Apply:** `ryoku materialize`, then `ryoku-shell reload`. The reload may
   crash Quickshell once or more (OpenSSL / `QCryptographicHash` while compiling
   QML, "Not restarting to avoid a crash loop"); the daemon brings it back in
   a few seconds. Confirm with `hyprctl layers` (`ryoku-widgets` present).
5. **Test** (popups don't show while Do Not Disturb is on: check
   `"dnd"` in `~/.local/state/ryoku/flags.json`; the toasts still land in the
   history panel): `notify-send -a Test -i firefox "Title" "Long body..."` and
   `notify-send -a Discord -u critical "Urgent" "Test"` (avoid `-A`: it blocks the
   terminal waiting for a click). Check errors with
   `journalctl --user -u ryoku-shell --since "-1min" | rg -i notif`.
6. **Undo everything:** `ryoku reset quickshell/shell/modules/notifications/NotificationCard.qml`,
   and delete `WindowRounding.js` from the overlay if present.

## Changelog

- **2026-09-29:** first version (translucent 0.80 card + Hyprland blur rule).
- **2026-10-15:** blur removed (rule deleted from `user.lua`), background made
  solid, padding 8 → 14px and inner spacing 4 → 6px. Then the background went
  from `surfaceContainerLow` to the darker `Theme.surface` and the accent
  gradient was removed (single flat colour, matches the rest of the system).
- **2026-11-25:** card border removed (`border.width: 0`); countdown outline kept.
  In the reference code below, replace the two `border.*` lines of the card
  (`border.width` / `border.color`) with `border.width: 0`.

- **2026-11-25 (later):** card follows `YuStyle.current` (T2.1). Hyprland
  rounding read removed.

## Reference code

The reference is `notifications/NotificationCard.qml` in this repo (version of
2026-11-25, style driven). `WindowRounding.js` is no longer used by the card:
corners come from the style, not from Hyprland rounding. Leave the old file in
the overlay or delete it; nothing imports it.

## Shape and motion per style (stage 2)

The card reads `shape`, `chamferSize`, `chamferCorners`, `edgeRoughness`,
`motionKind`, `glow` from `YuStyle.current` (defaults if a style lacks them:
rect, 0, all, 0, cut, 0).

- `shape: "rect"` (Oriental Brutalismo): the rounded `Rectangle` with border,
  hard offset shadow (level 2) and a bar countdown.
- `shape: "chamfer"` (Galdr): fill and 1px outline are one `ShapePath` polygon
  (`PathSvg`) with 45-degree cuts of `chamferSize * us` px; `diagonal` cuts top
  right and bottom left, `all` four. The stroke is on the same path, so no clip
  cuts it. Behind it, three accent strokes at low alpha scaled by `glow` (static,
  no pulse), plus a facet hairline 4px inside. The countdown bar runs between the
  bottom cuts.
- `shape: "ink"` (Shizuka): a rounded perimeter sampled every 6px and pushed
  inward by deterministic value noise (`edgeRoughness`), seeded from the
  notification id, app and summary, so repaints never change the edge. A wash
  halo sits under the body. The countdown is an ink drop that shrinks, trailing a
  tapering brush stroke that drains.
- `motionKind` plays inside the card (popups only, `compact: true`); the popup
  list adds no enter transition. `cut`: 45-degree mask wipe from the edge the
  popup slides from plus a 28px slide, no fade, no bounce. `settle`: blur to
  sharp, opacity and a 14px drop, `520 ms * motionScale` capped at 1200 ms, no
  bounce. `bloom`: scale 0.88 to 1 with opacity (no style uses it yet). Reduced
  motion (`Motion.reduce`) and `motionScale` 0 skip the entrance. A `settle`
  style leaves by fading in place; the others are flicked off the edge.
- `NotificationPopups.qml` grows the layer surface by `bleed` (12 px * `us`, never
  above the 16 px inset) on every side and shrinks the margins by the same amount,
  so the hard shadow and the glow are not clipped and the cards do not move.
  Namespace stays `ryoku-notifications`.

## Decoration (stage 3)

Driven by the style's `decor`, `secondaryRole` and `decorGlyphs` (see docs/TASKS.md). All static, drawn above the card fill and below the text, none when `unifiedFrame` is true. Galdr: none (the inner facet hairline was removed). Oriental Brutalismo: hanko, halftone, corner marks. Shizuka: ink wash, spatter, ghost glyphs; edge roughness 0.16 with the bite capped to 0.4 x padding. CJK font: first installed of Shippori Mincho, Noto Serif CJK JP, Noto Sans CJK JP (picked with `Qt.fontFamilies()`); this machine has Noto CJK, and a missing font falls back to the system face.

## Owner changes (2026-11-27)

These override earlier sections where they differ.

- The ink countdown follows `indicator == "ink"`, not `shape`.
- `ink` decoration works on any shape and is clipped inside the card.
- Shizuka is a straight card (`shape: "rect"`, radius 8).
- Oriental Brutalismo dot matrix: equal dots, one alpha.
- Galdr: `brackets`, `ruler` and `runes` decor tokens (GALDR.md 6.1).
- No card border in any style (`borderWidth` 0); Shizuka radius 20.
- Motion: `cut` is a straight horizontal wipe; Galdr uses `facet` (45-degree wipe, then one light bar).
