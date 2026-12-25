# Research: the muted text colour (`fgMuted`) in the light palettes: it is under the 4.5:1 that small text needs, in several decided entries (living document, one section per round).

Feeds a future entry on the text colours. Nothing here is a rule until the user adopts it. It comes from the tooltip's list of costs: the key text is 3.78:1 in light, the word of the notice about 4.0, the detail of a list row the same.

## Round 1 (2026-12-22): what the code does, the numbers, the sources

### What our code does

`objects/uikit/qml/NotchTheme.qml`: in the **light** palettes `fgMuted` is `fg` at **alpha 0.56** (`withAlpha(fg, 0.56)`); in the dark palettes it is the source theme's muted colour lifted for the black shell (`liftForBlack(..., 0.62)`). `fgMuted` is used 308 times in the QML (secondary text, icons in wells and bars, details, notices, keys, tab labels at rest, a muted switch track). Entries that depend on it: `list-row` (the detail and the icon), `notice` (the word), `tooltip` (the key text), `tab` (labels at rest), `switch` (the off track, an element not text).

### The numbers (measured with `lomo uidb contrast "muted text alpha"`, pairs added to `contrast-pairs.txt`, light columns only: the dark `fgMuted` is a different formula)

| `fg` alpha | on the card | on `softDeep` (a cap, a track) | on `softHover` | on the shell `bg` |
| --- | --- | --- | --- | --- |
| **0.56 (today)** | 4.02 | **3.78** | 3.94 | 3.90 |
| 0.62 | 4.88 | 4.52 | 4.77 | 4.71 |
| 0.68 | 5.98 | 5.45 | 5.82 | 5.73 |
| 0.74 | 7.39 | 6.61 | 7.14 | 7.01 |

(Ocean; Ember and Forest are within 0.1 of these.) Reading: today's muted text is **below 4.5:1 on every surface** it sits on; alpha 0.62 is the least that passes everywhere (4.52 on `softDeep`, a margin of 0.02), 0.68 passes with room.

### What the systems say

- WCAG 1.4.3 Contrast (Minimum): 4.5:1 for text under 18pt (or 14pt bold), 3:1 for larger text; it applies to text that is part of the interface, not to a disabled control or pure decoration. Our muted text is 9 to 11px: small text.
- Earlier rounds already say the same thing for single elements (notice research round 1: the word, 4.0 in light; tooltip: the key text).
- Not searched today: how other systems set their secondary text (Material's on-surface-variant, Apple's secondary label); no source on the hierarchy cost of a darker muted colour.

### Questions

1. **How dark the muted text is in light** (this round): alpha 0.56, 0.62, 0.68 or 0.74 of `fg`.
2. Later: whether icons and non-text parts (a muted switch track, a well icon) follow the same colour or only the text (3:1 is enough for them), and the dark palettes (5.4 to 5.9 on the dark card already pass).

### Not verified

- How the hierarchy reads when muted is close to `fg`: `fg` itself is `clampForLight(fg, 0.16)`, a near black; at 0.74 the muted text is about 1.3 times lighter than `fg`.
- The other sample themes and the user's palettes beyond the three sample ones; the muted colour over the notch's tinted surfaces.

### Sources

- W3C, [Understanding 1.4.3 Contrast (Minimum)](https://www.w3.org/WAI/WCAG22/Understanding/contrast-minimum).

## Round 2 (2026-12-22): decision, C (0.68)

The user chose **C**: in the light palettes the muted text is `fg` at alpha **0.68** (5.45 to 5.98 against the card, the cap, the hover tone and the shell; 6.03 on the card in Forest). The prototype and its specimen were deleted. What it costs: the secondary text is closer to the title in light (the hierarchy is weaker than at 0.56, stronger than at 0.74), and every muted icon and label in light gets darker, 308 uses. Migrated the same day at the user's request: `NotchTheme.fgMuted` in light reads `withAlpha(fg, 0.68)` (it was 0.56). The entries `notice` and `tooltip` still quote the old light figures in places; they should be re-measured. The dark palettes are untouched (5.4 to 5.9, already passing).
