# Research: the pill (a small labelled capsule in the notch panels and the window top bar): what it is used for, what the systems split it into, and the questions to prototype one by one (living document, one section per round).

Feeds the future `pill` entry, or the entries it splits into. Nothing here is a rule until the user adopts it. The size scale, spacing, radius, interaction states, tab and segmented control are decided: a pill must follow them.

## Round 1 (2026-12-22): census and the finding that one atom does four jobs

### What our code has

`objects/uikit/qml/NotchPill.qml`: a labelled capsule, 24 high (22 `compact`), radius 8, side padding 6, a 10px label, optional 11px icon; rest `softCard` (`softDeep` in a card), hover `softHover`, `active` = `softAccent`, `danger` and `success` tones, a 1.5px accent ring on keyboard focus, 0.45 when disabled. 12 files, about 50 uses in the notch (Wi-Fi 10, Bluetooth 7, VPN 5, Wellbeing 4, Tray 4, Services 3, Weather 2, Focus rules 2, Network 2, Today 1, Event 1) and 4 in the window's top bar.

Reading the labels and the `active` bindings of those uses, the same component does **four different jobs**:

| Job | Examples in the code | Count (rough) |
| --- | --- | --- |
| **A text action** (a small button) | Cancel, Skip break, Stop, +1 min, Save DNS, Forget, Open, Scan, Fastest in..., Back, Apps | about 20 |
| **A choice among a few** (modes of one setting, which the tab rule sends to the segmented control) | filters All, Active, Inactive; Interfaces, Apps; OpenVPN, NordLynx; EAP method, EAP phase 2; metered, MAC mode; draft minutes; days of the week (several can be on) | about 18 |
| **An on or off toggle** | On, Off, Enabled, Disabled, Visible, Hidden, Trusted, Block | about 8 |
| **A value shown** (not clickable) | a rule's value, a place name, a state | about 4 |

So the pill is a button, a segmented control, a toggle and a label chip at once. After the decisions on the tab and the segmented control, the choices belong to the segmented control; the days of the week (a multiple choice) are a group of toggles.

### What the systems do

Material 3 splits the capsule into four chips by job: **assist** (a helper action), **filter** (refine from a set, toggled), **input** (an entered value) and **suggestion**; the newer Expressive guidance merges assist and suggestion into buttons because they behave as single-action buttons. (Search of today: the Android chip guide; the Fluent 2 and chip-against-button-against-badge guidance was not found.)

### The doubts, in the order to ask them (one prototype each)

1. **One atom or several**: keep a single pill for everything, or split it by job (a small button for actions, the segmented control for choices, a toggle for on and off, a plain label chip for values).
2. **The small button**: what a 26 high text action looks like (shape, fill, the line language for hover).
3. **The toggle**: a switch (the 34 x 20 atom), or a toggle button with an active tone; and the multiple choice (days).
4. **The label chip**: a non-clickable value (22 compact): fill, text, tones for success and danger.
5. **Tones**: danger and success on actions and chips.

### Not verified in round 1

- Fluent 2's Tag, Badge and ToggleButton and the chip-against-button guidance of other systems; the exact count of uses per job (it comes from reading labels, not a full audit).

## Sources

- Android, [Chip (Compose)](https://developer.android.com/develop/ui/compose/components/chip)

## Round 2 (2026-12-22): the user's proposal, and the order of the questions

The user proposed: the toggle for the switches, the segmented control for the choices that change the view (what we called filter), the buttons for the actions, and **no capsule** for "Connected" (a notice, not a button). They asked to look closer at the boundary between a tab and a segmented control, and to see the multiple choice and the notice each in its own prototype, **before** deciding. So the pill is not retired yet. The order, one prototype each, the next one only after the previous is decided:

1. **The boundary between a tab and a segmented control** (research `tab-or-segmented.md`): the three view switches of the notch (Calendar, Focus, Weather) as a segmented control or as tabs.
2. **The multiple choice** (the days of the week, several on at once): how it is drawn.
3. **The notice** ("Connected"): text with no capsule, its tone and the dot.
4. Then the small button, the switch as a real component, and the window's own top bar (Dark and Light, the themes, Measures).

## Round 3 (2026-12-22): the split, as decided so far

Decided in `tab-or-segmented.md` round 4: the **choice among a few goes to the segmented control** (also with several on at once, for the days of the week), and a **view switch is a tab**. So of the pill's four jobs, the choice (about 18 uses) is assigned. Still to decide, one prototype each: the **notice** ("Connected", with no capsule), the **small button** (the text actions). The on or off toggle goes to the switch, as the user said; the switch as a component is to be written when its entry is.

## Round 4 (2026-12-22): the notice is decided

The notice (a state shown at the right of a row) is a 6px dot in the tone and the word in the muted colour, with no capsule: entry `notice`, component `UiNotice`. Of the four jobs of the pill, three are assigned (the choice to the segmented control, the toggle to the switch, the notice); left: the **small button** (the text actions), then the switch as a component and the tag question (the tier and status chips of this window).
