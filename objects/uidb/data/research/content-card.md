# Research: the notch content card (`CPU`, `GPU`, `RAM`, `DISK`, `Volume`, `Weather`, `Calendar`, `Theme hero`): how a clickable/focusable panel card shows the current item (pointer or keyboard) (living document, one section per round).

Feeds the future `content-card` entry. Found missing during the live migration of `lomo-shell` when `IslandBatteryMonitor.qml` still showed a `1.5px` accent focus ring on the `CPU` card after the atom components had been migrated.

## Round 1 (2026-12-23): census, systems, candidates

### What our code has

- `IslandBatteryMonitor.qml` (lines 47, 160, 294, 434, 547, 641): `border.width: focused ? 1.5 : 1` around `CPU`, `GPU`, `RAM`/`DISK`, `Net & Power`, `Services`, `System Tray`.
- `IslandBatteryControl.qml`, `IslandMediaPanel.qml`, `IslandThemePanel.qml`, `IslandClockToday.qml` had the same pattern (`1.5px` accent outline on focus, `1px` `softBorder` at rest).
- `NotchCard.qml` only defines the static rest card (`radius: 12`, flat `cardFill`, no outline) and no interaction/current state.

### What the systems say (WCAG 1.4.11, Material 3, Fluent 2, Atlassian)

- **WCAG 1.4.11 (Non-Text Contrast)**: any visual focus indicator must reach **>= 3:1** against adjacent colors. Soft surface shifts alone (~1.12:1 for `softHover` on `softCard`) fall below 3:1.
- **Material 3**: shifts surface tone + state layer overlay for hover/pressed; uses an outline/ring for keyboard focus on standalone interactive cards, and avoids wrapping multi-action cards in a single focus ring.
- **Fluent 2**: `focusMode` + explicit inner/outer outline rings when the entire card is interactive; disables outer focus on multi-action containers.
- **Atlassian Design System**: offset focus ring (`--ds-focus-ring`) to guarantee >= 3:1 contrast against varying card/page backgrounds.
- **Line language (this repo's `interaction-states.md`)**: `lomo` chose **no `1.5px` focus ring** on atoms, using instead a `softHover` tone plus a `2px` `accent` line (`left` on `list-row`, `bottom` on `tab`), with tone-only exceptions accepted for `button`, `segment` and `tile`.

### Candidates (one question; notch root `r24`, card `r12`, gap `6`, `padding: 6`, `UiRingGauge` / `UiIcon`)

- **A: tone only (`softHover`)** — quietest, matches `button`, `segment` and `tile`. Cost: ~1.12:1 contrast against `cardFill`, below WCAG 1.4.11 for keyboard-only navigation.
- **B: `softHover` + `2px` left `accent` line** — matches `list-row` (`interaction-states.md`, `>= 3:1` accent contrast). Cost: slightly asymmetric on square/wide cards inside a 2-column grid.
- **C: `softHover` + `2px` bottom `accent` line** — matches `tab` (`interaction-states.md`, `>= 3:1` accent contrast), balanced across 2-column cards. Cost: sits close to bottom labels/bars inside compact cards.
- **D: today (`1.5px` accent outline)** — baseline from `IslandBatteryMonitor.qml`. High visibility (passes 3:1), matches Atlassian/Fluent perimeter focus, but explicitly breaks the repo's `interaction-states` rule ("no `1.5px` ring").

### Not verified in round 1

- Exact contrast of `softHover` on `cardFill` across all 6 sample palettes in light mode (`lomo uidb contrast`).
- Whether `CPU`/`GPU` cards look better with the `2px` line spanning the full straight edge (inset by `radius: 12`) or centered short (`14px`–`24px`).

### Sources

- WCAG 2.1/2.2, [1.4.11 Non-text Contrast](https://www.w3.org/WAI/WCAG21/Understanding/non-text-contrast)
- Material 3, [Interaction states](https://m3.material.io/foundations/interaction/states/overview)
- Microsoft Fluent 2, [Card](https://fluent2.microsoft.design/components/web/react/card/usage)
- Atlassian Design System, [Focus ring](https://atlassian.design/foundations/focus-ring/)

## Round 2 (2026-12-23): decision, A

The user chose **A**: tone only (`softHover` when current, `softCard` at rest, no outline, no accent line), matching `button`, `segment` and `tile`. Written as entry `containers/content-card.md`, component `objects/uikit/qml/ui/UiContentCard.qml`, and specimen `objects/uidb/qml/specimens/ContentCards.qml`. Updated `foundations/interaction-states.md` to list `content-card` among the accepted tone-only exceptions. Deleted the prototype (`data/prototypes/content-card.md`) and specimen (`qml/prototypes/ContentCardSpec.qml`). What it costs: `softHover` on `softCard` is below WCAG 1.4.11 (3:1) for keyboard-only navigation, accepted with the choice for a calm, ring-free notch surface.
