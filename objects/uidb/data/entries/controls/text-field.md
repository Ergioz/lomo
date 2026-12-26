---
id = "text-field"
name = "Text field"
tier = "controls"
status = "adopted"
tokens = ["size.large", "radius.control", "icon.small", "space.6", "space.8", "color.softDeep", "color.accent"]
component = "UiTextField"
specimen = "TextFields"
grounds = ["softCard"]
---
# Text field: a borderless `softDeep` well (38 high, radius 6 in notch cards / 4 in windows) with an optional 16px leading icon and a 2px round-ended accent line inset 6px along the bottom edge on focus (adopted 2026-12-23, option A of the text-field prototype, research text-field.md).

Single-line input used for search, quick add, event titles, place search and passwords. At rest it has no border so forms stay quiet; when focused, a 2px accent bar marks the bottom edge in the same line language as `tab`.

## Follows
- Size scale: `38` (large step).
- Radius: concentric `6` inside a notch card (`r12`, `pad 6`), `4` inside a window card (`r8`, `pad 4`).
- Icon size: `16` for the optional leading `UiIcon` (`x: 12`, gap `8` to text).
- Spacing: `6` horizontal inset for the bottom focus line, `12` horizontal text padding, `8` between icon and text.
- Interaction states: disabled is `0.5` opacity with no focus line and no input; Escape always notifies the owner (`escaped`).

## Imposes
- No border at rest and no full outline on focus: the `softDeep` well separates the editable area from `softCard`, and focus is carried by the `2px` round-ended `accent` line (`height: 2`, `radius: 1`, inset `6` left/right) and the leading icon turning `accent`.
- Height is `38` everywhere; single line (`12px` `fg` text, placeholder `fgMuted` at `0.7` opacity).
- A form's title field may carry the form's actions at its trailing end (cancel and save as dense icon buttons, `6` apart and from the edge, `trailingInset: 58`); the form then has no footer row (decided 2026-12-26, option F of the form notice prototype, research `form-notice.md`).
- A warning about the form goes in the field (`message`): a `warning` icon and the message, both `fgMuted`, in the text's place; one too long scrolls once (after 1.2 s, 30 px per second, again on the pointer), then is cut with an ellipsis, like the title of `cover-plate`; the typed text is kept and returns when the owner clears `message`, which it does on `edited`. The field's height does not change.
- Do not add a `1px softBorder` at rest or a `1.5px` outline on focus.

## Drift
- `objects/uikit/qml/NotchTextField.qml` still uses `radius: 10`, a `1px softBorder` at rest, a `1.5px accent` outline on focus, and a `14px` icon (`NotchMetrics.iconMedium`). Six users in `objects/notch/notchclock/qml/`.
- 15+ raw `TextInput`s exist outside `NotchTextField` (`Lockscreen.qml`, `IslandThemeStudio.qml`, `NotchMonitor*.qml`, `NotchControl*.qml`).
- `docs/notch-ui-kit.md:93` still documents `radius: 10`, `14px` icon and `1.5px accent` focus outline.
- The event form (`IslandClockEvent.qml`) uses `UiTextField` with the actions and the warning in it (migrated 2026-12-26). The Calendar's quick add still shows the notice as a caption under its own field.
- `UiTextField` moves to `objects/uikit/qml/` at migration.

## Snippet
```qml
UiTextField {
    theme: theme
    icon: "search"
    placeholder: "Search apps…"
    onAccepted: runSearch(text)
    onEscaped: text = ""
}
```
