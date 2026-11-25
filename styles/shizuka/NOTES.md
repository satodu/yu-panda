# Shizuka style: value sources

Sources, relative to `art-concept/shizuka/`: `tokens/tokens.json` (T),
`SHIZUKA.md` (S, by section), `MANUAL.md` (M).

| Property | Value | Source |
| --- | --- | --- |
| `id` | `shizuka` | T `slug` |
| `name` | `Shizuka` | T `name` |
| `radius` | 40 | T `radius.card` |
| `radiusSmall` | 24 | T `radius.control` |
| `borderWidth` | 1 | S 5 and 6 (1px hairline); M ("1px hairline") |
| `shadowLevel` | 0 | T `shadow.note` (no diffuse shadow); S 6 |
| `padding` | 32 | T `space.pad` |
| `gap` | 20 | T `space.gap` |
| `iconScale` | 1.0 | S 11 (24px icon, 1.25px stroke): no scaling |
| `fontFamily` | `Inter` | T `font.body` |
| `fontWeight` | 300 | S 4 (body weight 300) |
| `letterSpacing` | 3.0 | S 4 (labels: 3px tracking) |
| `uppercaseLabels` | true | S 4 (labels uppercase) |
| `motionScale` | 2.5 | S 13 and T `motion.medium` (520ms) |
| `accentRole` | `primary` | T `color.primary` (one faded red mark) |
| `surfaceRole` | `surface` | T `color.canvas` / `color.card` |
| `indicator` | `ink` | S 13 (ink drifts, grows); S 11 (ink bloom) |

## Judgement calls

- `shadowLevel` 0: the concept allows a tiny contact shadow
  (T `shadow.contact`), but the contract has only none, soft, hard. Chose none.
- `motionScale` 2.5: assumes `Tokens.dur(ms)` is about 200ms. Shizuka's
  medium is 520ms, so 520 / 200 is about 2.5. Retune if the base differs.
- `letterSpacing` 3.0 is the label value. Body text in S 4 has no tracking;
  callers should apply it to labels and tags only.
- `fontFamily`: body family. Display (`Inter Tight`) and mono (`IBM Plex Mono`)
  do not fit one property.
- `surfaceRole` `surface` is a role name already used in this repo. A lighter
  role for cards (paper over canvas) may suit better; verify against `Theme`.
- "Irregular corners" from the brief is not expressible in the contract:
  only large soft radii (40 and 24) are used.
- Colours are intentionally absent. Concept primary stays design intent only.
