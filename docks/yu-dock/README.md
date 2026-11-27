# Yu Dock

One dock, three looks. The plank sits on a screen edge, wears the active
yu-panda style and changes with it, without a reload. It is flush with the edge by
default and can float off it.

## Install

From the repo root, with a ryostore checkout next to the repo (or set
`RYOSTORE_CHECKOUT`):

```sh
dev/dock-local.sh yu-dock
```

Then pick it: right-click the desktop, Edit desktop -> Dock -> Dock design &
settings. After a change, run the script again.

The folder does not load straight from the repo: `Dock.qml` imports `styles/`,
which the script copies from the repo's `styles/` into the packaged dock. Edit
styles in the repo's `styles/` only, then repack.

## Choosing the style

The dock reads `~/.config/yu-panda/style.json`, `{"style":"<id>"}`, where the id
is `oriental-brutalismo`, `galdr` or `shizuka`. The yu-panda style picker writes
that file. A missing file or an unknown id means `oriental-brutalismo`.

Colours always come from your colour scheme, through the role names in the style.

## Floating

Turn on **Dock flutuante** in the Yu Panda app. It writes
`~/.config/yu-panda/dock.json`:

```json
{ "floating": true }
```

The dock reads the file live. A missing folder or file, bad JSON or any value
other than `true` mean flush.

When floating:

- The plank stands a small gap off the edge (8 px at icon size 44, never under 4).
- Oriental Brutalismo and Shizuka round all four corners with the same radius.
- Galdr keeps its shape: cuts at the top right and bottom left, the other two
  corners square.
- The reserved space (when not hiding) and the menu clearance include the gap.
- With auto-hide on, the strip at the screen edge covers the gap, so the pointer
  can move from the edge to the plank. That strip takes clicks. With auto-hide
  off the gap is click-through.

## Now playing

Turn on **Mostrar música** in the Yu Panda app. It writes `"media": true` into
the same `~/.config/yu-panda/dock.json`; the other keys are kept. The default is
off, and anything other than `true` means off.

While something plays, a block follows the last app (at the bottom end on a side
edge): cover, title, artist, play/pause and next. A side edge has no room for
text, so it stacks the cover over the two buttons. With nothing playing the block
is gone.

| | Oriental Brutalismo | Galdr | Shizuka |
| --- | --- | --- | --- |
| Cover | square | cut at the top right and bottom left | round ink blot |
| Text | capital title, katakana line | runes, progress ticks | light type |
| New track | straight wipe | 45-degree facet reveal and light bar | slow settle |
| No cover | 音 | a rune | 音 |

- Hovering the block opens Ryoku's own music card, as Ryoku's dock chip does.
  The block releases it when the pointer leaves and when the block or the dock
  goes away. It does not open it inside the Stage Editor.
- **Next** is dimmed and inert when the player cannot skip.
- Long titles end in an ellipsis. With no artist the line is left out.
- The block is part of the plank: it follows auto-hide, floating, the input mask
  and the entrance. It never magnifies.
- With many apps the title narrows first (112 down to 76 at icon size 44), then
  the icons shrink. Very small docks drop the accent line, the ticks and the
  artist.
- It uses the shell's `Media`, `Music` and `MusicPreview` services only. Galdr
  asks `Music` for the playback clock while its ticks are on screen.
- Only local cover files are shown, which is what `Music.coverFor` returns.

## The three looks

| | Oriental Brutalismo | Galdr | Shizuka |
| --- | --- | --- | --- |
| Plank | straight, small radius, no shadow | crystal cut at 45 degrees, top right and bottom left | straight, soft radius |
| Decoration | dot matrix at the start, hanko at the end | targeting brackets, tick ruler, rune tag | ink washes, spatter, faint kanji |
| Active app | straight bar on the screen edge | bar with slanted ends | ink drop spreading behind the icon |
| Open-app marks | one katakana per window | one rune per window | a single ink drop |
| Hover | flat block rising from the edge | chamfered facet and a light bar | pale wash |
| Entrance | straight wipe | 45-degree facet reveal, then a light bar | slow fade and rise |
| Name tag | wipes in, hard offset shadow | facet reveal, accent filet | drifts in slowly |

No style draws a border around the plank, the icons or the tag, and the plank
casts no shadow. The only rim is the one printed on the hanko seal.

## What it does

- Pinned apps first, then running ones.
- Katakana or runes: one per open window, up to four; a "+" fourth means more.
  Shizuka shows one identical accent ink drop under every open app.
- Name tag on hover.
- Click opens or focuses, middle click opens a new window, right click opens the
  Ryoku dock menu.
- Follows the shared settings: edge, icon size, auto-hide, magnification.
- Hidden, it leaves a 3 px sliver on the edge. For a full-screen window it leaves
  nothing and takes no input.
- With many apps the icons shrink so the plank fits the edge.
- Reduced motion removes every animation.

## Sizes

The style numbers are sized for notification cards. At an icon size of 44 the
dock scales them as follows, then scales everything with the icon size.

| Dock measure | Rule | OB | Galdr | Shizuka |
| --- | --- | --- | --- | --- |
| Plank padding | `padding` x 0.25 | 7 | 7 | 8 |
| Gap per icon | `gap` x 0.375, rounded | 6 | 6 | 8 |
| Corner radius | `radius` x 1 | 4 | 0 | 20 |
| Chamfer | `chamferSize` x 1 | 0 | 14 | 0 |
| Strip on the edge side | fixed | 11 | 11 | 11 |
| Thickness | padding + icon + strip | 62 | 62 | 63 |
| Floating gap | fixed, at least 4 | 8 | 8 | 8 |

With the now-playing block on, Galdr's end grows to hold the whole tick ruler,
and Shizuka's end on a side edge grows to hold the large glyph.

Radius is capped at 45% of the thickness and the chamfer at 35%. `motionScale`
multiplies each base duration and every result is capped, so Shizuka's slow
settle stays under 1.2 s.

## Files

| File | Role |
| --- | --- |
| `Dock.qml` | host contract, window, input mask, hide and reveal |
| `Look.qml` | sizes, colours, type and motion taken from the style |
| `Prefs.qml` | reads `dock.json` live |
| `NowPlaying.qml` | the optional now-playing block |
| `Plank.qml` | app row and entrance |
| `PlankSkin.qml` | body, shadow and decoration |
| `Tile.qml` | one app: icon, hover, indicator, open-app marks, clicks |
| `NameTag.qml` | the hover tag |
| `lib/shapes.js` | polygon clipping and ink shapes |

## Limitations

- A dot, nail or other `indicator` value draws the bar; only `ink` is different.
- The input mask is rectangular, so the cut and rounded corners also take clicks.
- A magnified icon grows past the plank; only the part on the plank takes clicks.
- No separator between pinned and running apps, and no drag to reorder.
