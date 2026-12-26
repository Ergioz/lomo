---
id = "detail-page"
name = "Detail page"
tier = "containers"
status = "adopted"
tokens = ["size.26", "size.30", "size.50", "space.8", "radius.12"]
component = "UiDetailPage"
specimen = "DetailPages"
grounds = ["bg"]
---
# Detail page: what a drillable list row opens, replacing the list: a 26 high accent title line, a 50 high summary card, a card of list rows and two equal buttons at the bottom, back by the panel header (adopted 2026-12-26, option B of the expandable-row prototype, research expandable-row.md).

A device, a network or a connection has more to show and do than a row can hold. The row (entry `list-row`, `drillable`) opens a page that takes the place of the list, as the Wi-Fi view does for a network and now the Bluetooth view for a device. Chosen over a drawer under the row and over icons on the row (research `expandable-row.md`, rounds 1 to 7).

## Follows
- List row: every line of the page's card is a `UiListRow` (30 high, a well with an icon): read-only information with a value at the right, and settings with a `UiSwitch` (entry `switch`: the whole row is the target, Space and Enter toggle).
- Button: two buttons of the medium size (30, not dense), the main one and a danger one.
- Panel header: the back button is the shared header's (drill-down form), and it takes the same path as Esc.
- Spacing: blocks 8 apart (provisional role: gap between cards).
- Radius: 12 on the summary card and the rows card, the notch cards.

## Imposes
- The blocks, top to bottom, 8 apart: the title line (26 high, 11px semibold `accent`, `Name · Details`, one line cut with an ellipsis), the summary card (50 high, radius 12, `softCard`, padding 12 and 8: a 10px bold `accent` tag over one 10px `fgMuted` line), the rows card (radius 12, padding 4, `UiListRow`s), the buttons (two of equal width, 8 apart, medium size, the main one on the left, the danger one with the `delete` icon on the right).
- No back button of its own and no header in the page: Esc, the panel header's back and the page share one path that returns to the list.
- Information the user cannot change is a row with `clickable: false` and its value at the right (10px `fgMuted`); the keys skip it. A setting is a row with a switch. A row never has a second line.
- The danger action arms first (entry `button`): the first press changes the label to "Forget? Confirm" and the second confirms; the pointer leaving or Esc cancels. The key F does the same.
- Connect and Disconnect is one button: its label follows the state. The shortcut is the letter C (decided 2026-12-26); Space and Enter belong to the focused row.
- On the list, Enter and the chevron (entry `list-row`, `drillable`) open the page; Space keeps the main action of the row.

## Drift
- `NotchControlBluetooth.qml` still opens a drawer under the row (90 high) with `NotchPill`s, a `softAccent` row fill when connected (the entry `list-row` says the icon only), a 22 chevron button in a 26 box, and 34 high rows. It becomes this page and the drillable row. Not migrated.
- `NotchControlWifi.qml` already has the page (title line 26 + summary 50 + settings card + two 30 buttons); its settings card is a hand-built card with `NotchToggleSwitch`, not rows. Not migrated.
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
