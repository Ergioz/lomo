---
id = "notice"
name = "Notice"
tier = "atoms"
status = "adopted"
tokens = ["space.6", "tone.success", "tone.warning", "tone.danger"]
component = "UiNotice"
specimen = "NoticeList"
grounds = ["softCard"]
---
# Notice: a state shown at the right of a row, with no capsule: a 6px dot in the tone and the word in the muted colour (adopted 2026-12-22, option B of the notice prototype, research notice.md).

A notice tells the state of a thing ("Connected", "Paired", "Connecting", "Blocked"). It is information, not an action: it has no capsule, no hover and no focus, so it cannot be taken for a button. It sits in the trailing slot of a row, the place of the state that must always be visible.

## Follows
- Spacing: 6 between the dot and the word.
- Interaction states: none, because it is not interactive.
- The list row: it is what goes at the right of a row when the state is a word.

## Imposes
- A dot of 6px in the tone and the word in `fgMuted`, 10px, 6 apart, vertically centred; the right margin of the row is 8.
- Tones: neutral (the dot in `fgMuted`), success, warning, danger.
- The word always says the state without help from the colour (colour alone is never enough); the dot only reinforces it. The dot takes 3:1 as a non-text shape (measured on the Ocean palettes: warning 3.66:1 on white, 7.99:1 on the dark card), and the word (`fgMuted`) keeps 7.5:1 dark and 5.98:1 light on the card (the light muted colour was 4.0 until it became `fg` at 0.68 on 2026-12-22: measured with `lomo uidb contrast`).
- No capsule, no fill, no border. A thing the user can click is a button, a switch, a segmented control or a tab, never a notice.
- A short word (one or two), a semantic metric reading (e.g. CPU/GPU temperature `40°C` in Monitor, decided 2026-12-24 option B of `temp-badge`), or a read-only service status in a row (Monitor `Services`, decided 2026-12-24 option B of `service-status-pill`). A longer explanation is the detail of the row, shown on hover.

## Drift
- The pill still draws these states as capsules in the notch (about 4 uses of `NotchPill` for a value or a state, and the state words of the toggles that the switch will replace: On, Off, Enabled, Visible, Trusted). Each becomes a notice or a switch.
- Static metadata in header rows (the `tier` and `status` labels in this window) uses plain muted text with no container, no capsule and no dot (decided 2026-12-23, option C of the tag prototype, research `tag.md`; no separate `tag` atom).
- The component is `objects/uidb/qml/ui/UiNotice.qml`; it moves to the kit at migration.

## Snippet
```qml
UiNotice { theme: theme; text: "Connected"; tone: "success" }
UiNotice { theme: theme; text: "Blocked"; tone: "danger" }
```
