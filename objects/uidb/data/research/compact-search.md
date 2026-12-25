# Research on compact search inputs with a trailing `/` shortcut keycap in notch drill-down views (compared against the adopted `38px` `UiTextField`).

Feeds an extension to `text-field` (`UiTextField` `dense` / `height` and optional `shortcutKey` prop). Nothing here is a rule until the user adopts it. Came from the `NotchMonitorProcesses.qml` audit in `objects/uidb/data/backlog.md`.

## Round 1 (2026-12-24): census, systems, first question

### What our code does
- **Adopted atom** (`UiTextField.qml`, entry `text-field`): `height: 38`, `radius: 6` (notch) / `4` (window), `softDeep` borderless fill, `16px` leading `UiIcon`, `2px` round-ended bottom `accent` focus line (`inset 6px`), **no** trailing shortcut keycap prop.
- **Live notch search inputs** (`objects/notch/notchbattery/qml/`):
  - `NotchMonitorProcesses.qml`: **`height: 26`**, `r6`, `2px` bottom accent line, `16px` `UiIcon`, trailing `/` keycap.
  - `NotchMonitorDisk.qml`: **`height: 26`**, trailing `/` keycap.
  - `NotchMonitorNetwork.qml`: **`height: 26`**, trailing `/` keycap.
  - `NotchMonitorServices.qml`: **`height: 26`**, trailing `/` keycap.
  - `NotchControlVpn.qml`: **`height: 30`**, trailing `/` keycap (2 instances: Countries & Cities).
  - Note: all `26px` / `30px` sizes are on our adopted `size-scale` (`22, 26, 30, 38`).

### What design systems say
- **Microsoft Fluent 2**: dense desktop/toolbar inputs sit at `24–28px` (Small); standard desktop inputs at `30–32px` (Medium).
- **Apple HIG (macOS)**: compact toolbar search fields sit around `28–32px`, reserving `36–44px` for touch-friendly iOS fields.
- **Material Design 3**: comfortable touch-oriented inputs (`36–56px`), not tuned for dense desktop overlay panels.
- **Trailing shortcut keycap (`/`)**: common pattern in keyboard-first panels/docs to signal how to focus the input; hidden once focused or non-empty so it never competes with text or a clear button. Uses our adopted flat borderless `r4` `softDeep` / `softCard` keycap (`16px` high, `9px` bold `fgMuted`).

### Questions, in the order to prototype (one per prototype)
1. **What height should the notch drill-down search input use: `26px` (`A`, matching Monitor), `30px` (`B`, matching VPN and standard row height), or `38px` (`C`, reusing `UiTextField` unchanged)?**

### Candidates for prototype 1 (`compact-search`)
Drawn inside a real `Monitor › CPU` toolbar row alongside the `26px` Group/Refresh `UiIconButton`s (with a second preview row showing focused state + `2px` bottom `accent` line):

- **A: `26px` dense (`UiTextField` compact + `/` keycap)** — Matches `26px` `UiIconButton`s sitting beside it on the exact same row (zero height mismatch) and saves vertical space inside the `300px` notch detail pane. Cost: slightly tighter vertical padding around `16px` icon and `12px` text.
- **B: `30px` standard (`UiTextField` medium + `/` keycap)** — Matches `NotchControlVpn.qml` and `UiListRow` (`30px`), giving more breathing room around the `16px` icon and `/` keycap. Cost: `4px` taller than the `26px` icon buttons beside it (or icon buttons grow to `30px` too).
- **C: `38px` today (`UiTextField` default + `/` keycap)** — Zero new size variant on `UiTextField`. Cost: noticeably tall and heavy inside a `300px` notch detail pane; `12px` taller than adjacent `26px` icon buttons.

### Not verified
- Contrast of the flat borderless `/` keycap inside a `softDeep` search well (if the keycap also uses `softDeep`, it disappears — needs `softCard` or `softHover` inside the field).
- Exact vertical padding on macOS NSSearchField in current Sequoia/Tahoe builds.

### Sources
- Microsoft Fluent 2 — Input/SearchBox sizing: https://fluent2.microsoft.design/
- Apple HIG — Search fields: https://developer.apple.com/design/human-interface-guidelines/search-fields
- Material Design 3 — Search: https://m3.material.io/components/search/overview
- `objects/uikit/qml/ui/UiTextField.qml` (adopted `38px` text field)

## Round 2 (2026-12-24): decision, A (`26px` dense + optional `shortcutKey`)

The user chose **A (`26px` dense)**:
- Extended `UiTextField.qml` with `dense: false` (`38px` default, `26px` when `true`), optional `shortcutKey: ""` (`16px` `r4` flat `softCard` keycap hidden when focused or non-empty), `inputActiveFocus`, `clearFocus()`, and `downPressed()`.
- Migrated `NotchMonitorProcesses.qml` search bar directly onto `UiTextField`.
- Deleted the closed prototype (`data/prototypes/compact-search.md` and `qml/prototypes/CompactSearchShapes.qml`).

What it costs: tighter vertical padding around the `16px` icon and `12px` text inside `26px` dense inputs; `NotchControlVpn.qml` (`30px`) and other Monitor search bars can migrate during their own passes.
