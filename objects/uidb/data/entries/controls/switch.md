---
id = "switch"
name = "Switch"
tier = "controls"
status = "adopted"
tokens = ["color.accent", "color.accentFg", "color.fgMuted", "color.softCard"]
component = "UiSwitch"
specimen = "SwitchRows"
grounds = ["softCard"]
---
# Switch: the on or off toggle at the right of a row, 34 x 20, a solid muted track off and the accent on, with a check or a cross in the knob so the state is not told by colour alone (adopted 2026-12-23: look, size, fixed knob on press, Space/Enter toggle decided).

A switch flips a setting that applies at once (Night light, Wi-Fi). It is the state that must always be visible in a list row, so it goes in the trailing slot of `UiListRow`; the whole row is the click target (Space toggles, as the kit says). The switch is purely visual: the row owns the click.

## Follows
- List row: it lives in the trailing slot, 8 from the right edge.
- Interaction states: it has no marker of its own; the current item is its row.
- Spacing: knob inset 2 (an exception, below).

## Imposes
- Track 34 x 20, radius 10; knob 16, inset 2, radius 8. These sizes are a chosen exception (the user chose today's size over 22 or 26 high candidates): 20 is not on the size scale and the inset 2 is not on the spacing list. Do not "fix" them.
- Off: solid `fgMuted` track (7.51:1 dark, 5.98:1 light against the card; 4.02 before the light muted colour became `fg` at 0.68), knob `softCard`, a 10px cross in `fgMuted` (Material Symbols `close`) in the knob. On: `accent` track (9.85 dark, 5.28 light), knob `accentFg` (11.20 dark, 5.28 light against the track), a 10px check (`check`) in `accent`.
- The knob is at the left when off and at the right when on; colour 150ms, knob 160ms out-cubic. On press, the knob stays fixed at 16px (decided 2026-12-23, no Material-style grow): the owning row already applies the shared `pressed` rule (scale 0.98 and 10 percent `fg` layer).
- Keyboard model (decided 2026-12-23): focus lands on the owning `UiListRow` (the 30px target), and both `Space` and `Enter` toggle the switch (W3C APG switch pattern).
- Nothing else carries the state alone: the track colour, the knob position and the glyph always agree.
- The click target is the whole row (30 high), not the 20 high track (WCAG 2.2 target size is 24).
- A switch is never next to a notice that says the same thing ("On", "Off"): the switch is the state.

## Drift
- `NotchToggleSwitch` (kit, 5 uses in the notch, 2 in the gallery) draws `softTrack` off (1.66 dark, 1.25 light against the card) with a white knob and no glyph; the white knob is invisible on the light off track and weak (1.88) on the dark accent. Obsidian's CSS switches are 34 x 20 too and not audited.
- Disabled is decided (entry `interaction-states`: 0.5 opacity; the row that owns the click does nothing and is skipped by the keys); `UiSwitch` dims with `enabled: false`. Pressed is decided (entry `interaction-states`) and belongs to the row that owns the click: the whole row, switch included, takes the layer and the 0.98; the knob stays fixed at 16px. Keyboard model is decided (`Space` and `Enter` toggle on the row).
- The 10px glyph and the 1.25 scale of the laptop were not looked at on the real screen.
- The component is `objects/uidb/qml/ui/UiSwitch.qml`; it moves to the kit at migration.

## Snippet
```qml
UiListRow {
    theme: theme
    icon: "wifi"
    title: "Wi-Fi"
    onClicked: on = !on
    UiSwitch { theme: theme; checked: on }
}
```
