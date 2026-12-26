---
id = "radius"
name = "Corner radius"
tier = "foundations"
status = "adopted"
tokens = ["radius.root", "radius.card", "radius.control", "radius.inner", "pad.root", "pad.card", "pad.well"]
specimen = "RadiusScale"
grounds = ["bg"]
---
# Corner radius: a rule, not a table: every radius is its parent's radius minus the padding between them, floor 4, from a root each surface supplies (adopted 2026-12-21, options B, N3, P4 and c of the radius prototypes).

How round a surface is. Every radius is derived from the surface it sits in: the inner radius is the outer radius minus the padding between them, never below 4. Nested outlines then keep the same distance at the corners as at the sides (corner gap x1.00). The rule is shared by windows and the notch; each supplies its own root radius. Chosen over the kit's earlier visual scale 16/14/10/8, whose corner gap was x1.28 to x1.31 (research: `data/research/radius.md`, rounds 1 to 5).

## Follows
- Nothing: radius is a foundation. The window box (window 12 inside a 4px ring = 16) was already concentric by design and stays as it is.

## Imposes
- One rule: `child radius = max(parent radius - padding, 4)`. Compute inner radii from the parent, never copy a value from elsewhere.
- Two roots exist today. Window: outer window `22` (Niri `WINDOW_RADIUS`, `ScreenFrame.cornerRadius`, ring `22 + 4 = 26`), body gap `6`, block `16`, padding `8`, card `8`, padding `4`, control `4`, well or track padding `3`, inner `4` (window `22` decided 2026-12-23, option B of the window-block-radius prototype). Notch panel: island body `24`, margin `12`, card `12`, control `6`, well or track padding `3`, inner `4` (the floor). The card's padding is `12` around loose content (text, readouts, controls) and `6` around a list of rows, which carry their own inset; the control radius is `6` in both (at `12` no control reaches the corner, so the rule has nothing to keep concentric).
- The padding is part of the design: it is what makes the chain exact. A different padding needs a different radius, and the other way round.
- Floor 4: a derived radius below 4 is 4 (the inner step inside a well or track is the only place the floor still lifts a value, and its corner gap is small there).
- Card padding: 4 in a window (from the chain); in the notch 12 around loose content and 6 around a list of rows (chosen 2026-12-26 on real captures, over 6 everywhere: at 6, titles and steppers did not line up with the rows and the chart touched the edge).
- A circle or a pill is half the height and is used only where a round form has a meaning (avatars, switch tracks, icon buttons, badges); everything else takes the rule.
- A new root (a menu, a dialog, a popover) picks its own radius and padding and derives the rest. Record it here.

## Drift
- Not migrated yet: the code and `docs/notch-ui-kit.md` still use the old scale 16/14/10/8 (14 on cards, 10 on controls, 8 on inner steps), notch side margins 22 and window cards with the same 12; `qml-lint` still rejects the new values.
- `WINDOW_RADIUS` (`objects/lomo-ctl/rs/src/targets/mod.rs`) and `ScreenFrame.cornerRadius` (`objects/notch/qml/ScreenFrame.qml`) are still `12` instead of the adopted `22`.
- The census of radii in `objects/**/*.qml` (12 distinct values, 2026-12-21) is in `.scratch/style-registry/plan.md`.

## Snippet
```qml
// window: block 16 > (8) card 8 > (4) control 4 > (3) inner 4 (floor)
Rectangle { radius: 16; Rectangle { x: 8; y: 8; radius: 8; Rectangle { x: 4; y: 4; radius: 4 } } }
// notch panel: island 24 > (12) card 12 (padding 12, or 6 around rows) > control 6 > (3) inner 4 (floor)
```
