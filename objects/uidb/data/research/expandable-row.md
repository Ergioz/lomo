# Research: the expandable list row (a row that opens to show details and actions, the Bluetooth device list): what the code does, what the systems say, and the questions to prototype one by one (living document, one section per round).

Feeds a future entry (probably an extension of `list-row`, which today forbids a second line of text and has no accordion). Nothing here is a rule until the user adopts it.

## Round 1 (2026-12-26): census, systems, first question

### What our code does (`objects/notch/notchbattery/qml/NotchControlBluetooth.qml`)

- Closed row: 30 high, radius 6, `softAccent` fill when the device is connected, `softHover` on hover or keys, a 2px accent bar on key focus. Icon 16, title 11px, a state word at the right (`Connected · 82%`, `Paired`, `Pair`, `Blocked`, `Connecting...`), then a 26 chevron button (`chevron_right`, rotates 90 degrees when open).
- The row click does the main action (connect, disconnect, pair, cancel). The chevron (or Enter) opens the drawer.
- Open row: 90 high (30 + 60), height animated 150 ms. The drawer holds one line of metadata (address, Trusted, Wake, Battery, 10px `fgMuted`) and one row of four `NotchPill`s, 6 apart: main action (Disconnect / Connect / Pair / Cancel), Trust / Trusted, Block / Unblock, Forget (trash icon, danger, arm then confirm).
- Keyboard: Up/Down move, Space does the main action, Enter opens, T / B / F do trust / block / forget on the open row (shown in the hint footer).
- Drift against decided entries: the row is `softAccent` when connected (the entries say `active` is an accent icon only), the radius is 6 (row is 4), the chevron button is 22 inside 26 (icon button is 26 or 30), the pills are `NotchPill` (24 high) not the 26 button, the open group has no separate tone from the row.
- Width: the panel body is about 252 (236 inside the drawer inset). Measured in the prototype (round 1): Connect, Trust, Block and Forget with its icon fit on one line with the decided 26 button (about 226). The real labels are longer (Disconnect, Trusted, Unblock, Forget?): the longest set is still to be measured before A is judged.

### What the systems say

- **Apple HIG, disclosure controls**: a disclosure button shows and hides functionality tied to one control. In lists, a chevron means "goes to another view"; a detail or info button is for more information and does not navigate. The row tap and the disclosure are two separate targets.
- **GNOME HIG, inline toolbars (work in progress page)**: controls that apply only to some items go in the row itself, so it is clear which item they act on. libadwaita `AdwExpanderRow` reveals or hides rows below it and takes prefix, suffix and action widgets: the expanded content is more rows.
- **Fluent 2, tree**: the chevron expands, and quick actions replace badges on hover. StrataKit (an adjacent library, not Fluent 2) says at most two inline actions, hidden until hover or focus, one when there is an error. Microsoft Core AI design system warns against more than one or two quick actions per item.
- **Material 3 (Expressive) and Eufemia**: an expandable item is a header with an optional trailing value plus a content section; these are third-party implementations, no official page found.
- **KDE Plasma `ExpandableListItem`** (the QML type of the desktop we imitate): a row with a default action, an expand arrow and a content area; the same shape as our code.

Common shape: a chevron or disclosure toggles; the row body keeps its own main action; the expanded content is either more rows, or a short toolbar; inline quick actions are capped at about two.

### Not verified

- No official Material 3 page on inline actions of an expandable item.
- The "about two" cap comes from StrataKit and one Microsoft design-system page, not from Fluent 2 itself.
- Apple HIG wording on expandable rows with several actions was not found (only the swipe actions docs).
- The width of the longest label set (Disconnect, Trusted, Unblock, Forget?) on one line was not measured yet (the first estimate by hand was wrong).

### The doubts, in the order to prototype

1. **Where do the four device actions live when the row is open?** (this prototype)
2. What opens the row: the chevron button at the right, or the row itself, with the main action moved elsewhere.
3. The connected tone: `softAccent` row fill (today) against the decided `active` accent icon.
4. The metadata line (address, Trusted, Wake, Battery): where it goes, since `list-row` forbids a second line.
5. The armed Forget (two presses): how the arm is shown in the chosen place.

### Candidates for question 1

All four are drawn with the decided pieces (`UiListRow`, `UiButton` dense, `UiIconButton` dense, `UiNotice`); only the place of the actions varies.

- **A: drawer, labelled buttons** (today's idea): metadata line, then a row of `UiButton` 26. Cost: the shortest label set fits one line, the longest (Disconnect, Trusted, Unblock, Forget?) may wrap and make the drawer taller.
- **B: drawer, icon buttons**: metadata line, then four `UiIconButton` 26 with tooltips. Cost: meaning only by tooltip, which the keys show at once; short (about 34 below the row).
- **C: drawer, action rows**: four `UiListRow`s (30 each) under the row, each with its own icon. Reuses the one decided row and reads without tooltips. Cost: 120 more pixels, so at most two devices fit the list while one is open.
- **D: inline on the current row**: no drawer, the row stays 30; the current row replaces its state word by four `UiIconButton`s (Fluent and GNOME: controls in the row). Cost: four exceed the "one or two" cap, the title is squeezed (about 70 left), and the state word is hidden while current.

## Sources

- Apple HIG, disclosure controls: https://developer.apple.com/design/human-interface-guidelines/disclosure-controls
- Apple HIG, lists and tables: https://developer.apple.com/design/human-interface-guidelines/lists-and-tables
- GNOME HIG, inline toolbars: https://wiki.gnome.org/Design/HIG/InlineToolbars
- libadwaita, AdwExpanderRow: https://gnome.pages.gitlab.gnome.org/libadwaita/doc/main/class.ExpanderRow.html
- Fluent 2, tree usage: https://fluent2.microsoft.design/components/web/react/core/tree/usage
- StrataKit, TreeItem: https://app.unpkg.com/@stratakit/structures@0.3.2/files/dist/TreeItem.d.ts
- Microsoft Core AI design system, Tree: https://microsoft.github.io/coreai-design-system/components/Tree/
- Eufemia, list: https://unpkg.com/@dnb/eufemia@11.8.2/docs/uilib/components/list.md
- KDE Plasma, ExpandableListItem: https://api.kde.org/qml-org-kde-plasma-extras-expandablelistitem.html

## Round 2 (2026-12-26): decision on question 1

The user chose **D: the four actions inline on the current row**, no drawer (the row stays 30). A, B and C and their prototype were deleted.

What D costs and what it changes for the remaining doubts:

- Four icon buttons exceed the "one or two inline actions" cap of the systems (StrataKit, Microsoft Core AI). Accepted by the user; the cap is a reason to keep the icons dense (26, 4 apart) and to check the title width with long device names.
- The state word (Connected, Paired, Blocked) is hidden while the row is current. Trusted and Blocked are states now visible only on the icon buttons (`on`) or not at all.
- There is no chevron and no open state: "open" becomes "current" (hover or keys). Doubt 2 (what opens the row) turns into: how do the keys reach the four icons, and does the pointer need the row to be current first.
- The metadata line (address, Wake, Battery) has no drawer. `list-row` already shows a `detail` after the title on the current row, but the four icons take that space. Doubt 4 stays open.
- The armed Forget (two presses) uses `armed` of `UiIconButton` (entry `icon-button`: the danger arm); doubt 5 reduces to checking that it reads in 26.
- The connected tone (doubt 3) is unchanged by D.

Doubts left, in the order to prototype (one each, each with its own research round first):

1. Keys: how the keyboard reaches the four icons (today Space does the main action, Enter opens, T / B / F act on the open row).
2. Where the metadata (address, Wake, Battery) goes now that the row has no second line and no drawer.
3. Trusted and Blocked: how a state shows when the state word is hidden.
4. The connected tone: `softAccent` row fill (today) against the decided `active` icon.
5. The armed Forget at 26.

## Round 3 (2026-12-26): doubt 1, how the keyboard reaches the four icons

### What our code does

- Today Up/Down move between devices, Space does the main action, Enter opens the drawer, T / B / F trust, block and forget on the open row; the hint footer lists them. The icons are never focused: there is no drawer.
- `UiIconButton` already draws the 2px accent bar (12 high at 26) when it is `current` or has `activeFocus`, and takes the keys Enter and Space. The text of the `icon-button` entry still says "no line"; the code and `interaction-states` (every component gets the bar) are the newer rule. Entry text to fix at adoption.
- `interaction-states` decided the nested case (round 4 of `keyboard-focus-line.md`): the outer block shows a soft rail (`opacity 0.35`, 2 wide, `max(12, h - 24)` high) and the focused inner element keeps the crisp bar. On a 30 row that rail is 12 high, on a 26 button the bar is 12.48 high: both at 12, in the same 30 px, 8 px apart.

### What the systems say

- **WAI-ARIA APG, roving tabindex / grid**: one element of a composite widget is in the Tab sequence, the others are reached with arrows. The grid pattern is the one with row actions as cells (Facebook's write-up has "Mark Finished" and "Delete" per row); its keyboard model was not confirmed.
- **Windows nested UI**: focus moves around the nested controls of a list item only until the user presses B, which returns it to the item; Enter or the arrows enter the item.
- **Apple HIG, focus and selection**: let people bring focus to content elements such as list items, not to controls such as buttons; a row's buttons are reached another way.
- **GNOME (GtkListBox, a developer post)**: by default every row is in the focus chain, which hurts rows that contain buttons; the post treats a list as one Tab stop with the arrows inside.
- **Primer ActionList**: trailing action buttons can appear on hover and can be keyboard focused individually.
- **WAI-ARIA listbox actions example**: the buttons appear on hover or focus and are exposed with `aria-actions` from the option.

Three models appear: arrows enter the row and move between its buttons (APG, Windows); each button is its own Tab stop (Primer, GtkListBox default); the buttons are not focused and shortcuts act on the row (Apple's separation of content and controls).

### Not verified

- The keyboard model of the Facebook grid write-up (only the markup was seen).
- No official Material 3 page on focus order of trailing actions.
- GNOME's guidance is a developer blog post, not the HIG.
- The 12 + 12 high bars (row rail and button bar) at 8 apart were computed from the entries, not seen on a screen; the prototype draws them.

### Question 1 and its candidates

The marker is fixed to the decided rule (the nested one) in every candidate that focuses an icon, so the question is only the keys. Each card shows two moments: Down lands on the row (the row is current, the four icons appear), then a key reaches Trust.

- **A: arrows enter the row** (APG, Windows nested UI): Right goes from the row to the first icon, Right and Left move between the four, Left from the first or Esc returns to the row. Cost: Right means two things (enter, then move); every row costs a key to reach a button.
- **B: shortcut letters, icons not focused** (Apple, today's code): T, B and F act on the current row at once, C or Space the main action; the icons are the pointer's targets and show the letter in their tooltip. Cost: nothing to see for the keys but the hint footer; a letter per action to learn; no marker on the icon.
- **C: Tab walks the icons** (Primer, GtkListBox default): Tab and Shift+Tab move between the four icons of the current row, Up and Down keep moving rows. Cost: Tab leaves the list after the last icon only if the owner says so; one more key to remember than A.

## Round 4 (2026-12-26): decision on doubt 1, A

The user chose **A: arrows enter the row**, after noting that the Control Center power-profile row already works that way (Up and Down between controls, Left and Right inside the control, Space and Enter apply, soft rail on the card plus the crisp bar on the segment, tooltip at once with the keys). B and C and their prototype were deleted.

Left open by this choice (to decide before the entry):

- What the right edge does after the last icon: stop, or wrap to the first (the Control Center row wraps, `powerProfileFocusCol` uses a modulo).
- Whether T, B and F stay as shortcuts beside A (two ways to one action).
- What Enter does on the current row now that there is no drawer: the main action like Space, or enter the icons like Right.
- The weight of the two bars when focus is on an icon: the decided nested rule makes the row's rail soft (`0.35`) and the icon's bar crisp; the user asked whether the row's bar should stay more opaque. Not changed until they answer.

### Round 4, answers (2026-12-26)

- The nested rule stays as adopted: soft rail (`0.35`) on the row while an icon has the focus, crisp bar on the icon. The user meant exactly that.
- Right after the last icon wraps to the first (like the Control Center row).
- T, B and F stay as shortcuts beside A.
- Enter: the user does not know. Proposed: the main action like Space (in the Control Center the audio list and the profile row use Space and Enter for the same action, footer `␣/↵ Apply`); Right is the only key that enters the icons. Not confirmed.
- Enter (confirmed by the user, 2026-12-26): the main action like Space; Right is the only key that enters the icons. Doubt 1 is closed.

## Round 5 (2026-12-26): doubt 2, where the metadata go

### What our code shows

The drawer showed one line: address, `Trusted`, `Wake`, `Battery 64%` (10px `fgMuted`). With option D there is no drawer and the row's trailing slot holds four icons, so the title has about 74 of 252 px. `list-row` already puts a `detail` after the title on the current row, but it is cut with an ellipsis before the title is: with 74 px it shows nothing. The state word (`Connected · 82%`, `Paired · 64%`) is visible at rest and hidden while the row is current, so the battery also disappears on the current row.

What each piece is worth (from the code and the user's own use): the battery is the one that changes and is looked at; the address only tells two devices with the same name apart; `Wake` is read-only information; `Trusted` becomes the `on` state of its icon (doubt 3, not this one).

### What the systems say

- Windows 11 settings shows the battery as a line under each device's name (one source, a how-to page, none showed the address). macOS puts the battery of a keyboard or mouse in the pane of that device. GNOME Quick Settings shows no battery for connected devices (an extension adds it). The address appears in `bluetoothctl info` and was not found in a settings pane of any of the three.
- Microsoft's guidance on infotips: a tooltip is progressive disclosure for descriptive text; important text must not hide there. Its status bar page: a status bar carries information that is mainly status and useful but not crucial; users never have to check it to operate; it can be hidden, so it is never the only place for essential information.
- NN/g on progressive disclosure: what is visible on first sight signals importance; secondary material goes to a secondary area.

### Not verified

- Where Windows, macOS and GNOME show the Bluetooth address (not found in their settings panes, which does not prove they never do).
- The Windows battery line comes from a how-to page, not Microsoft's own guideline.
- The three Microsoft pages are old Win32 guidelines.

### Candidates

- **A: a one-line tooltip on the title** (Microsoft infotip, progressive disclosure): hovering or keying the row shows `F4:6D:04:19:AC:27 · Wake · Battery 64%`. Cost: the `tooltip` entry says a tooltip names a control; this one carries data. With the keys it shows at once on every Down press and covers the next row.
- **B: a status line under the list** (Microsoft status bar): a `22` high `fgMuted` 10px line under the list with the current device's address, Wake and battery. Cost: 22 px of the list height always, and the line is empty when no row is current.
- **C: nothing more is shown** (Windows and macOS show only the battery): address and Wake are dropped from the panel; the battery stays in the state word at rest. Cost: two devices with the same name cannot be told apart, and the battery disappears while the row is current.

## Round 6 (2026-12-26): question 1 reopened, D withdrawn

### What happened

After seeing option D with the title cut to about 74 px and the metadata left without a place, the user proposed: two main actions on the closed row (Connect/Disconnect and Forget), Enter on the row expands it and shows the information and the two other buttons. Asked about the Wi-Fi view, which does it differently, the user wanted to see all of it drawn. So:

- Option D of question 1 is **withdrawn**. The doubt 1 decision (A, arrows enter the icons; right after the last icon wraps; T, B, F stay) holds only if icons stay on the row; it is suspended with this question.
- "Enter does the main action" (confirmed earlier) is **withdrawn**: with a drawer or a detail page, Enter expands or opens (as in the Wi-Fi view and today's Bluetooth code). Space keeps the main action.
- The prototype of doubt 2 (metadata) was deleted: with a drawer or a page the metadata have a place, so the doubt may disappear. Doubt 3 (Trusted and Blocked) too depends on this question.

### What the Wi-Fi view does (`NotchControlWifi.qml`)

- A row is 30 high with one chevron at the right; click and Space connect or disconnect; Enter or the chevron opens a **detail page** that replaces the list (NetworkManager settings card, switches such as auto-connect and metered, then two buttons of equal width at the bottom: Connect/Disconnect and Forget, `dense: false`, Forget armed with two presses; F as a shortcut, Esc back).
- Keys in the list (footer): Up/Down move, Space connect, Enter Details or Password.

### What the systems say (added)

- Microsoft (list-detail, dual-screen) and Oracle (master-detail, drill-down): drill-in fits navigation built on going down a level and quick jumping between items; expand in place suits less detail. Oracle lists expand/collapse and drill-down as distinct patterns for different amounts of detail. SAP: the opened item must stay marked in the list.
- Not found: libadwaita NavigationView and Apple HIG on drill-in against expand (the searches returned other systems).

### Not verified

- The libadwaita and Apple wording on drill-in against inline expand.
- Whether Space (main action) stays unambiguous in the list when Enter expands: the Wi-Fi footer shows it does there.

### Candidates

- **A: two icons on the row, Enter opens a drawer**: the current row shows Connect/Disconnect and Forget as icon buttons; Enter expands a drawer with the information line and the two other buttons (Trust, Block). Cost: the Forget is one click from the list (armed with two presses); two ways to Forget (icon, and drawer has none).
- **B: like the Wi-Fi view**: the row has only the chevron; Enter opens a detail page that replaces the list: information, Trusted and Blocked as switches, Connect/Disconnect and Forget at the bottom. Cost: a new view to build, and the list is out of sight while the page is open.
- **C: chevron and a drawer with everything**: the row has only the chevron; Enter expands a drawer with the information line and the four buttons (Connect, Trust, Block, Forget). The first candidate A of the first round with the title wide again. Cost: Forget two keys deep, and the four labelled buttons almost fill the line (about 226 of 236).

## Round 7 (2026-12-26): decision on question 1 (reopened), B

The user chose **B: the row has a chevron, Enter opens a detail page that replaces the list, as the Wi-Fi view does** (information, Trusted and Blocked as switches, Connect/Disconnect and Forget at the bottom). A and C and their prototype were deleted.

What this settles:

- Doubt 2 (where the metadata go): in the page. Doubt 3 (how Trusted and Blocked show): as switches in the page. Both closed by the choice, no prototype.
- Space on the list keeps the main action; Enter opens the page (as in Wi-Fi); Esc returns; F forgets (armed with two presses). The option-A keys of the icons (arrows into the row) are void: there are no icons on the row.

What the prototype drew without an entry behind it (to settle before an entry is written, one question each):

1. **The page header**: the prototype drew a back button and a title by hand. The entry `panel-header` (42 high, `UiIconButton` back, no hairline) probably is the header of the page; to check.
2. **The information rows** (address, battery, wake: a key in `fgMuted` at the left, a value in `fg` at the right, 26 high) have no entry: a prototype of its own.
3. **The switch rows** (Trusted, Blocked): `SwitchRows` exists as a specimen; to confirm the row (26 high here against the entry).
4. **The chevron on every row**: the Wi-Fi view draws a bare chevron at 0.55 opacity; the prototype used a filled `UiIconButton` (26) on all rows, which is heavy in light. Research `tile-chevron.md` may already cover it.
5. **The connected tone**: `softAccent` row fill (today) against the decided `active` icon.
6. The page needs its own keys footer (Enter, Esc, F, and what T and B do on the page).

## Round 8 (2026-12-26): check of points 1 to 3 against the entries and the Wi-Fi code

Checked, no prototype needed:

- **Header (point 1)**: the sub-view does not draw a header. The shared `NotchPanelHeader` (the `panel-header` entry, drill-down form: `UiIconButton` back with `chevron_left`, title 14 bold and subtitle 10 muted) shows a back button whenever a sub-view is open, and its back runs `handleEscape()`, "the same path as Esc: steps out of a detail before leaving the sub-view" (`IslandBatteryPanel.qml`). The Bluetooth page gets back for free if `handleEscape` closes the page first. The hand-drawn back button of the prototype (with `arrow_back`) was an improvisation against the entry and is dropped.
- **Switch rows (point 3)**: entry `switch`: the switch goes in the trailing slot of a `UiListRow` (30 high, well 22 with an icon), the whole row is the click target, Space and Enter toggle it, there is no notice beside it. The prototype's 26 high rows with a bare switch broke this. Trusted and Blocked become `UiListRow` with the icons `verified_user` and `block`.
- **Information rows (point 2)**: `list-row` already allows "the state at the right: a notice, a switch or a value" and the specimen draws a value as a 10px `fgMuted` text. Address, Battery and Wake become `UiListRow` with `clickable: false` and a value at the right (icons: `tag`, a battery glyph, `alarm`). No new entry.

Left open:

- How the page says which device it is. The Wi-Fi detail draws its own 26 high title line (`<name> · Settings`) and a 50 high summary card above the settings card (heights in `NotchControlWifi.qml`, `viewMode === "detail"`). Options: the same two lines; or only the title line.
- Keys on the page: Up and Down between the two switch rows, Space and Enter toggle, the information rows are skipped by the keys, F forgets (armed with two presses); where Connect/Disconnect gets a key (Space belongs to the switch row): a letter, as C, or Tab to the bottom buttons.

### Round 8, answers (2026-12-26)

- The page says which device it is the way the Wi-Fi detail does: a 26 high title line plus a 50 high summary card.
- Connect/Disconnect on the page gets the letter C (as the shortcuts of the list); Space and Enter stay on the switch rows.

## Round 9 (2026-12-26): doubt 4, the chevron on a list row

### What our code and the entries do

- Wi-Fi row (`NotchControlWifi.qml`): a 26 target at the right, a bare `chevron_right` 16 at opacity 0.55 (1.0 and `fg` on hover or keys), a 22 pill at radius 6 in `softHover` on hover of the chevron only. The Bluetooth row today has the same chevron.
- Entry `tile` (research `tile-chevron.md`, chosen 2026-12-24, option B): the chevron is quiet at rest (a bare 16 glyph); hovering its own 30 wide target shows a 22 x 22 pill, radius 8, `fg@0.16` (off) behind it, 5 px from the edge so the glyph sits 8 from the edge; only the pill lights, never the tile. Radius 8 matches the tile's icon well. The list row's well is radius 4.
- Entry `icon-button`: 26 or 30, `softDeep` fill at rest; the prototype of the open question drew it on every row, which is heavy in light.
- Precedent: `launcher-grid-card` shows a trailing `UiIconButton` only on the selected card.
- Space on the list keeps the main action, so the chevron needs a target of its own (the row click connects).

### What the systems say

- Apple (UIKit disclosure indicator, HIG lists and tables): the chevron is displayed by default on every row that drills in; a detail info button is a different control that does not navigate.
- Microsoft (progressive disclosure controls): subtle affordances that get fuller on mouse-over suit secondary UI, but controls hidden until hover suffer from poor discoverability.
- Material (older list guidance): checkboxes appear only on hover and focus on desktop; no rule about chevrons found.

### Not verified

- libadwaita `AdwActionRow` arrow and Material 3 trailing icon list item (the search returned neither).
- The contrast of the hover pill on a list row (`fg@0.16` was measured on `softCard` for the tile; a row sits on `softCard` too, but the current row is `softHover`: not measured).
- Whether a pill of 22 at radius 4 looks right beside the well (radius 4); the tile took 8 to match its well.

### Candidates (question: how the drill-in chevron of a list row looks and when)

- **A: as the tile**: a bare 16 chevron on every row, quiet at rest, and the 22 pill (radius 4, like the well) only when the chevron itself is hovered. Cost: nothing at rest says the chevron is a button apart from the row; no tooltip rule yet for a bare glyph.
- **B: a filled icon button on every row** (the decided `icon-button`, 26, `softDeep`): always a button, named by its tooltip. Cost: a grey square on every row, which weighs in light.
- **C: an icon button only on the current row** (like the selected launcher card): the other rows are clean; the current row shows the filled button. Cost: not visible at rest; the user finds it by hovering or by the keys.

## Round 10 (2026-12-26): decision on doubt 4, A

The user chose **A: a bare 16 `chevron_right` on every drillable row, quiet at rest, and a 22 x 22 pill (radius 4, like the row's well, `fg@0.16`) only while the pointer is on the chevron, 5 px from the edge so the glyph sits 8 from it**: the `tile` rule with the radius of the list row. B and C and their prototype were deleted.

What it costs: nothing at rest says the chevron is a button apart from the row; a tooltip rule for a bare glyph is not decided (the `Details` tooltip with its key `↵` is proposed). The pill contrast on the current row (`softHover`) was not measured.

### What is left, and why no prototype

- **The connected tone** (doubt 5): already decided by the user on 2026-12-22 in the entry `list-row` ("Active": the icon in accent, the well, the title and the row do not change). The `softAccent` row fill of today's code is drift, not a question. Reopens only if the user withdraws that rule.
- **The key footer** (doubt 6): the style is the entry `hint-footer`; the content is code (list: Up/Down move, Space Connect/Disconnect, Enter Details; page: Up/Down move, Space toggle, C Connect, F Forget, Esc Back).
- The page: title line 26 plus a summary card 50 (as Wi-Fi), `UiListRow` rows (information read-only with a value at the right, Trusted and Blocked with `UiSwitch`), two buttons of equal width at the bottom (30, Connect/Disconnect main, Forget danger armed), back through the shared panel header (= Esc).

Next: adopt (entry and component), the user's decision.
