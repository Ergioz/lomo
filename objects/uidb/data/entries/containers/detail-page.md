---
id = "detail-page"
name = "Detail page"
tier = "containers"
status = "adopted"
tokens = ["size.26", "size.30", "size.50", "space.6", "space.8", "radius.control", "color.sectionFill"]
component = "UiDetailPage"
specimen = "DetailPages"
grounds = ["bg"]
---
# Detail page: what a drillable list row opens, replacing the list: a 26 high accent title line, a 50 high summary section, a section of list rows and two equal buttons at the bottom, back by the panel header (adopted 2026-12-26, option B of the expandable-row prototype, research expandable-row.md).

A device, a network or a connection has more to show and do than a row can hold. The row (entry `list-row`, `drillable`) opens a page that takes the place of the list, as the Wi-Fi view does for a network and now the Bluetooth view for a device. Chosen over a drawer under the row and over icons on the row (research `expandable-row.md`, rounds 1 to 7).

## Follows
- List row: every line of the rows section is a `UiListRow` (30 high, a well with an icon): read-only information with a value at the right, and settings with a `UiSwitch` (entry `switch`: the whole row is the target, Space and Enter toggle).
- Button: two buttons of the medium size (30, not dense), the main one and a danger one.
- Panel header: the back button is the shared header's (drill-down form), and it takes the same path as Esc.
- Surfaces: summary and rows are two sections (entry `surfaces`; 2026-12-26, option A of the captures, over one section holding both).
- Spacing: blocks 6 apart, the buttons 8 apart from each other.
- Radius: 6 on both sections.

## Imposes
- The blocks, top to bottom, 6 apart: the title line (26 high, 11px semibold `accent`, `Name · Details`, one line cut with an ellipsis), the summary section (50 high, padding 12 and 8: a 10px bold `accent` tag over one 10px `fgMuted` line), the rows section (padding 6, `UiListRow`s), the buttons (two of equal width, 8 apart, medium size, the main one on the left, the danger one with the `delete` icon on the right).
- No back button of its own and no header in the page: Esc, the panel header's back and the page share one path that returns to the list.
- Information the user cannot change is a row with `clickable: false` and its value at the right (10px `fgMuted`); the keys skip it. A setting is a row with a switch. A row never has a second line.
- The danger action arms first (entry `button`): the first press changes the label to "Forget? Confirm" and the second confirms; the pointer leaving or Esc cancels. The key F does the same.
- Connect and Disconnect is one button: its label follows the state. The shortcut is the letter C (decided 2026-12-26); Space and Enter belong to the focused row.
- On the list, Enter and the chevron (entry `list-row`, `drillable`) open the page; Space keeps the main action of the row.

## Drift
- `NotchControlBluetooth.qml` uses this page and the drillable row (migrated 2026-12-26); its Power, Visible and Scan controls are still `NotchPill`s. An unpaired device has the main button alone (`dangerText: ""`).
- `NotchControlWifi.qml` uses this page (migrated 2026-12-26): `C` connects, the Auto-connect row takes the keys; its Metered and MAC rows hold a segmented control the keys do not reach, and the DNS field with its button is a block of its own in the rows section.
- The Bluetooth page's rows (Address, Wake) use the icons `tag` and `alarm`; a battery row uses a battery glyph chosen by the level. Not drawn on the real screen at scale 1.25.
- The component is `objects/uikit/qml/ui/UiDetailPage.qml`.

## Snippet
```qml
UiDetailPage {
    theme: theme
    title: "MX Keys · Details"
    summaryTag: "PAIRED"
    summaryLine: "F4:6D:04:19:AC:27 · Battery 64%"
    primaryText: dev.connected ? "Disconnect" : "Connect"
    dangerText: forgetArmed ? "Forget? Confirm" : "Forget"
    dangerArmed: forgetArmed
    UiListRow { theme: theme; icon: "tag"; title: "Address"; clickable: false
        Text { text: dev.address; color: theme.fgMuted; font.pixelSize: 10 } }
    UiListRow { theme: theme; icon: "verified_user"; title: "Trusted"; onClicked: dev.trusted = !dev.trusted
        UiSwitch { theme: theme; checked: dev.trusted } }
}
```
