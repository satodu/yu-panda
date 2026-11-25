# Art concepts

Sibling repo: `/run/media/panda/panda/Projects/satodu/art-concept`
(its own git history). It holds three concepts, each with one master reference,
144 prompts, guides, design tokens, CSS components, an example page and Remotion
demos. The docks take their look from one of these.

| Concept | Mood | Primary | Master reference |
| --- | --- | --- | --- |
| Oriental Brutalismo | dark, editorial, dry | crimson `#A31C1B` (latest commit sets `#980281`) | `oriental-brutalismo/ORIENTAL BRUTALISMO.md`, `MANUAL.md` |
| Galdr | dark, primitive Nordic cyberpunk, minimal | ice `#8FF3FF` | `galdr/GALDR.md`, `MANUAL.md` |
| Shizuka | aged paper, ink, calm and strange | shu `#A8473A` | `shizuka/SHIZUKA.md`, `MANUAL.md` |

## Rules shared by all three

1. Everything depends on **one primary colour**. Changing it recolours the art.
2. **No pure `#000000` or `#FFFFFF`.** Each concept has its own tinted black and
   white (`color.black`, `color.white` in its tokens).

## Where the numbers are

- `<concept>/tokens/tokens.json` is the single source. `tokens.css` and
  `components.css` derive from it.
- `<concept>/docs/` has guides 01 to 14 (10 to 14 are generated from tokens;
  Oriental also has 15).
- `<concept>/PROMPTS.md` has image, icon, banner and other prompts.
- `<concept>/examples/showcase.html` shows components with a live primary swap.
- Fonts: `fonts/` and `npm run fonts` in the art-concept repo.
- Assets: `npm run assets` writes 24 SVG+PNG assets to `out/assets`.

## Mapping a concept to a dock

A dock must not hardcode colours: it uses `Tokens` and follows the user's scheme.
Translate a concept like this:

- Primary colour -> an accent used sparingly (active nail, focus mark). Read it
  from the scheme where possible; use the concept primary only as the design
  intent and for the preview.
- Tinted black / white -> the plank and tag surfaces, via `Tokens` roles.
- Shapes, spacing and type from the concept's master reference become the
  geometry of the plank, the icon tiles and the name tag.

Which concept goes first is **undecided**. Ask the owner.

## Licences

`art-concept` has `LICENSE` and `LICENSE-ART`. Read both before reusing art or
fonts in a published dock.
