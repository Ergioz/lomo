# Research: the switch (the on or off toggle at the right of a row): what our code does, what the systems and WCAG say, and the questions to decide one at a time (living document, one section per round).

Feeds the future `switch` entry and the component `UiSwitch`. Nothing here is a rule until the user adopts it. The switch is the "state that must always be seen" of a list row (entries `list-row`, `notice`) when the state is a setting the user flips.

## Round 1 (2026-12-22): census, contrast of today's switch, systems

### What our code does

`objects/uikit/qml/NotchToggleSwitch.qml`: a 34 x 20 track (radius 10), a 16px white knob with an inset of 2, the track `softTrack` off and `accent` on, 150ms colour and 160ms knob animation. It is purely visual: the owner's row holds the `MouseArea`. 5 uses in the notch (Night light and two more in the theme panel, the Focus rules, the clock event) and 2 in the kit gallery. Obsidian draws its switches as 34 x 20 in CSS (the generator comment says so; the real selectors are not audited yet). Thunar and GTK have the adw-gtk3 switch (backlog: checkbox and select).

Drift against the foundations already decided: the height 20 and the knob inset 2 are off the size scale (22, 26, 30, 38) and the spacing list (4, 6, 8, 12); the width 34 is nobody's step.

### Contrast of today's look (measured with `lomo uidb contrast switch`, pairs added to `contrast-pairs.txt`)

| Pair | Ocean dark | Ocean light | Ember light | Forest light |
| --- | --- | --- | --- | --- |
| track off against the card (`softTrack` / `softCard`) | 1.66 | **1.25** | 1.25 | 1.25 |
| track on against the card (`accent` / `softCard`) | 9.85 | 5.28 | 5.02 | 5.13 |
| knob (white) on the track on | **1.88** | 5.28 | 5.02 | 5.13 |
| knob (white) on the track off | 11.16 | **1.25** | 1.25 | 1.25 |

Reading: the off switch is below the 3:1 of non-text contrast in every theme, and **in the light palettes the white knob on the off track is 1.25:1, nearly invisible**; in dark the white knob on the on track is 1.88:1 (the accent is light there), so the "on" is carried by the track colour and the position, not by the knob.

### What the systems say (two searches today, partial)

- **WCAG 1.4.11 Non-text contrast** (W3C Understanding): a meaningful visual cue needs 3:1 against its background; a toggle switch is one of the document's own examples and a contrast between on and off of 3:1 is enough. A 2023 W3C list thread asked whether the track or only the thumb must reach 3:1 in the off state and reached no definitive answer (list discussion, not normative).
- A government design system lists 3:1 for its toggle and asks for a **non-colour indicator** (a text label or a distinctive shape); a German accessibility handbook says a **border** is usually the visual indicator of a switch. A commentary on 1.4.11 lists a barely visible thumb on a near-matching track in the off state as a typical failure. Our row already puts a word (notice) at the right, so the state is not colour-only when a notice is next to it.
- **Material 3**: the track is 52 x 32; the handle is 16 when off, 24 when on, 28 when pressed (Flutter's generated defaults and two ports agree).
- Not found: Apple HIG, Fluent 2 and libadwaita dimensions.

### Questions, in the order to prototype (one per prototype)

1. **Size**: which scale step the switch takes (22 or 26 high, or today's 20) and what the knob inset and width follow from. The look stays as today in this prototype.
2. **Look of off and on**: the colours of track and knob so that off and on reach 3:1 where it matters, in dark and light (a border, a knob in `fg`, an icon in the knob).
3. **Current item**: the marker of a switch under the pointer or the keys (the line language of `interaction-states`), as the row already marks itself; probably nothing of its own.
4. Pressed, disabled and the motion.

### Not verified

- Apple HIG, Fluent 2 and libadwaita numbers for the switch.
- Whether the W3C's 3:1 applies to the off track, the thumb or both.
- Obsidian's real switch selectors and sizes.
- Whether a 22 high target is acceptable when the whole row (30) is the click target (WCAG 2.2 target size minimum is 24; the row carries it).

### Sources

- W3C, [Understanding 1.4.11 Non-text Contrast](https://www.w3.org/WAI/WCAG22/Understanding/non-text-contrast); W3C WAI list, [off state of a toggle](https://lists.w3.org/Archives/Public/w3c-wai-ig/2023OctDec/0073.html); W3C, [Switch pattern](https://www.w3.org/WAI/ARIA/apg/patterns/switch)
- Flutter, [M3 switch issue](https://github.com/flutter/flutter/issues/148498) and [generated switch defaults](https://flutter.googlesource.com/mirrors/flutter/+/HEAD/dev/tools/gen_defaults/data/switch.json); UX4G, [toggle](https://ux4g.gov.in/components/toggle); BFIT-Bund, [Wechselschalter](https://handreichungen.bfit-bund.de/accessible-uie/1.0/wechselschalter.html)

## Round 2 (2026-12-22): decision on the size, A (today's 34 x 20), an exception to the scale

The user chose **A** on the prototype `switch-size`: the switch stays **34 x 20, knob 16, inset 2**. The prototype and its specimen were deleted. It is a choice against the foundations, not a reading of them: 20 is not on the size scale (22, 26, 30, 38) and the inset of 2 is not on the spacing list (4, 6, 8, 12). The entry will list it as an **accepted exception** with the reasons the options B, C and D lost (a 22 or 26 switch is bigger, or its knob smaller, than the one the user knows). A 20 high control also sits below the 24px target minimum of WCAG 2.2; the row (30 high) carries the target as the whole row is the click area. Cost: `qml-lint` and the size scale's drift list must name the switch as an exception, and the Obsidian switches (34 x 20 already) stay as they are.

## Round 3 (2026-12-22): research for the look of off and on

Today's look fails the 3:1 of non-text contrast (round 1). Research (one search today): Material 3 draws the off track in a surface container colour with a **2dp outline** and the off thumb in the outline colour (Material 2 had no outline), the thumb 16 off, 24 on, 28 pressed; Material and Toyota's design system both offer an **icon in the thumb** (a check when on, a cross when off) so the state is not colour alone; Apple says colour must not be the only signal. libadwaita's look was not found.

Measured on our themes (`lomo uidb contrast switch`; dark first, light second, Ocean): the off track as a fill of `fgMuted` at 55 percent is 3.11 and 1.97 against the card, so **a fill cannot reach 3:1 in light without being nearly solid**; a solid `fgMuted` or a 1.5px `fgMuted` outline is 7.51 and 4.02. On the on track, the knob `accentFg` (black in dark, white in light) is 11.20 and 5.28 against the accent, against 1.88 and 5.28 for the white knob of today. The on track itself is 9.85 and 5.28 against the card.

Candidates (all 34 x 20, decided): **A today** (`softTrack`, white knob); **B outline** (transparent track with a 1.5px `fgMuted` border, a 12px `fgMuted` knob inside the border; on: `accent` fill and an `accentFg` knob of 16); **C solid muted** (off track solid `fgMuted`, knob in the card colour; on as in B); **D = C with a glyph in the knob** (a 10px check on, a cross off), so the state does not rest on colour alone. Costs: B shrinks the off knob to 12, so the knob changes size when it moves (as in Material); C makes an off switch as heavy as an on one (the on is told by the accent and the position); D adds noise at 16px.

### Not verified in round 3

- Apple's and libadwaita's own off look; whether the 3:1 applies to the track or only to the thumb (round 1).
- The look at scale 1.25 of a 1.5px border on a 20 high track.
- The disabled and pressed looks (a later question).

### Sources for round 3

- Material, [Switches](https://material.io/components/switches) and the [Android switch docs](https://github.com/material-components/material-components-android/blob/master/docs/components/Switch.md); Apple, [Toggles](https://developer.apple.com/design/human-interface-guidelines/toggles); Toyota, [toggle design](https://dx-playbook-prev.toyota-europe.com/cds/components/forms/toggle-pages/design/); Android, [Compose switch](https://developer.android.com/develop/ui/compose/components/switch)

## Round 4 (2026-12-22): decision on the look, D

The user chose **D**: the off track is a solid `fgMuted`, the knob has the card colour, and a 10px glyph in the knob (a check when on, a cross when off); the on track is `accent` with an `accentFg` knob. The prototype and its specimen were deleted. Written as the draft entry `controls/switch.md`, the component `UiSwitch` and the specimen `SwitchRows`. What the choice costs: the off switch is as heavy as the on one (the on is told by the accent, the position and the check); 10px glyphs are small and are not checked on the laptop at scale 1.25; `NotchToggleSwitch` and its 7 users must change when the shell migrates. Open: pressed, disabled, motion (Material grows the pressed knob), the keyboard model.

## Round 5 (2026-12-23): decisions on knob motion and keyboard model

The user decided both remaining points of the `switch` entry:
- **Knob motion on press (2 A)**: the knob stays **fixed at 16px** (no Material-style grow on press). The owning `UiListRow` already applies the shared `pressed` rule (`scale: 0.98` and 10 percent `fg` layer), so growing a 16px knob inside a `34 × 20` track with a 10px glyph adds unnecessary complexity.
- **Keyboard model (3 A)**: focus goes to the owning `UiListRow` (30px click target), and both **`Space` and `Enter` toggle** the switch (W3C APG switch pattern).

Updated in `data/entries/controls/switch.md`. No design question remains open for `switch`; only the hand check of the 10px glyphs at scale 1.25 on the laptop and migration of `NotchToggleSwitch` / Obsidian remain.
