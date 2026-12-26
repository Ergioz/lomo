# Research: the settings row with a description (the NordVPN settings toggles: Kill Switch, Auto-connect, LAN Discovery, Real-time protection): what our code does, what the systems say, and the question to prototype (living document, one section per round).

Feeds a possible extension of `list-row` (which forbids a second line, ever) or a new row. Nothing here is a rule until the user adopts it.

## Round 1 (2026-12-26): census, systems, first question

### What our code does (`NotchControlVpn.qml`, `SettingToggleRow`)

- A hand-made row: 34 high, radius 6, no icon well, the title 11px semibold `fg` over a subtitle in the micro size (`fontMicro`, `fgMuted`, cut with an ellipsis), a `UiSwitch` at the right (8 from the edge), the click on the whole row, `softHover` for hover and keys, a 2px accent line 16 high on key focus, pressed 0.98 and a layer.
- Four uses: Kill Switch ("Block traffic if VPN drops", and while armed "Cuts traffic when VPN is off · press again"), Auto-connect ("Connect automatically on startup"), LAN Discovery ("Allow local network devices"), Real-time protection ("Block scams, phishing, and ads"). The armed text of Kill Switch is feedback of a two-press action, not only a description.
- Decided entries that bear on it: `list-row` (30 high, a well of 22 with an icon always, one line of title, no second line ever; the `detail` after the title only on the current row, cut before the title); `switch` (the switch in the trailing slot of a row, the whole row is the target); `tile` (38 high, the title over a 10px status line, the one place the shell has two lines); `size-scale` (22, 26, 30, 38).
- Width: the panel body is about 252. With a well (4 + 22 + 8), a switch (34 + 8 + 8) and the title "Real-time protection" (about 105 px at 11px medium) a `detail` after the title has little room: in the prototype (round 1) it shows "Block scam…", about ten letters of the 31.

### What the systems say

- **libadwaita `AdwSwitchRow`** inherits `AdwActionRow`, so a title and a subtitle under it in a boxed list is the normal GNOME shape (a libadwaita 1.8.2 sample sets both). A page said the ActionRow subtitle property was deprecated since 1.3; this was not confirmed (probably an accessor).
- **Material 3 list item**: the two-line item with supporting text under the headline is 72 (tokens), against 56 for one line; three lines 88 (a Material 1 spec says 72 for two-line, 88 for three; the M3 numbers come from token pages).
- **Fluent 2 Switch**: the label is a noun or short noun phrase; for more detail it recommends a switch field with an info button or helper text; no description slot found.
- **Apple (SwiftUI, UIKit)**: grouped sections have a footer under the group (a Settings schema: "additional text to display below the group box"; an Expo example puts a footer under a section holding a Toggle). Apple's current HIG text on toggles was not retrieved.

Common shapes: the description under the title in the row (GNOME, Material), under the group as a footer (Apple), or in an info button (Fluent).

### Not verified

- The deprecation of the ActionRow subtitle in libadwaita.
- Apple HIG's current guidance on toggle explanations and footers (only API pages found).
- The M3 two-line 72 comes from token pages; the Material 1 spec says 72 as well; the M3 spec page itself was not read.
- Nothing else: the visible length of the `detail` was measured in the prototype ("Block scam…").

### Candidates (question: where the description of a setting goes)

All four rows follow the decided pieces (well, switch, size scale), only the place of the description varies; D is today's row, drawn as a baseline and breaking the entries.

- **A: the detail on the current row** (the `list-row` rule as it stands): 30 high, the description after the title only on the current row. Cost: hidden at rest, cut to a few letters on a long title; the armed Kill Switch text is lost unless the row is current.
- **B: a two-line row of 38** (tile layout, GNOME `AdwSwitchRow`, Material two-line): title over a 10px muted description, always visible. Cost: breaks the "no second line, ever" of `list-row` (a second row type to adopt), 8 px more per row.
- **C: the description of the current row in a line under the group** (Apple footer, made dynamic): rows stay 30, one 22 high line under the card shows the explanation of the current row. Cost: 22 px, empty with no current row, the eye leaves the row.
- **D: today** (34 high, no well, a 9-10px subtitle under the title): the baseline; it breaks `list-row` (no well, 34, second line) and the radius (6).

## Sources

- libadwaita, AdwSwitchRow: https://gnome.pages.gitlab.gnome.org/libadwaita/doc/1.5/class.SwitchRow.html
- libadwaita 1.8.2, switch-row.ui sample: https://sources.debian.org/src/libadwaita-1/1.8.2-1/doc/tools/data/switch-row.ui
- Material 1, lists: https://m1.material.io/components/lists.html
- Compose Material 3, ListItem: https://developer.android.com/reference/kotlin/androidx/compose/material3/ListItem.composable
- Fluent 2, Switch usage: https://fluent2.microsoft.design/components/web/react/core/switch/usage
- Apple, UIListContentConfiguration grouped footer: https://developer.apple.com/documentation/uikit/uilistcontentconfiguration-swift.struct/groupedfooter().md
- Apple, SwiftUI Section footer: https://developer.apple.com/documentation/swiftui/sectionconfiguration/footer.md

## Round 2 (2026-12-26): decision, B

The user chose **B: a two-line row of 38**: title over a 10px muted description, always visible, the well of 22 and the switch at the right (the tile's layout, `AdwSwitchRow`, Material two-line). A, C and D and their prototype were deleted.

What the choice costs:

- The rule "no second line of text, ever" of `list-row` gets one exception, limited to settings with a switch whose description must be read at rest; a list of things keeps one line.
- 8 px more per row (38 against 30): four settings take 152 against 120.
- The armed Kill Switch text ("press again") is the same second line, set by the owner.

Applied in the same pass: entry `atoms/list-row.md` (the exception and the two-line row), `UiListRow` (`subtitle`, 38 high when set, the `detail` not drawn), the specimen `ListRows`. The VPN migration is a separate decision (entry Drift and backlog).
