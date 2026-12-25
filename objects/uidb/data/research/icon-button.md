# Research: the icon button (a button that is only a glyph: refresh, add, search, settings, remove): what the code does, what the systems say, and the questions to decide one at a time (living document, one section per round).

Feeds the future `icon-button` entry and the component `UiIconButton`. Nothing here is a rule until the user adopts it. It is also the base of the close and new-tab buttons of the tab.

## Round 1 (2026-12-22): census, what is already decided, the questions

### What the code does

`objects/uikit/qml/NotchIconButton.qml`, **45 uses** outside the kit: a square (`size` 32 by default; 26 in 12 uses, 24 in 9), radius 10 (8 under 30), **no fill at rest**, a glyph tinted by `tone` (muted by default; accent about 18 uses, danger 5, fg 2, success 1), a `softHover` hover (`softDanger` or `softSuccess` for those tones), `toggled` (a `softAccent` fill: an on state), `emphasis` (a light **gradient** fill in accent and secondary for the main action, against decision 13 of the kit), `focused` (a 1.5px accent ring), `available` (0.38 opacity), pressed scale 0.94. Glyph 15 (`iconLarge`) from 30 up, 14 below.

### Already decided elsewhere (not asked again)

- Size: 30 (26 in dense places) (entry `size-scale`; the code's 32 and 24 go).
- Hover and keys: one current item, the `softHover` tone; for a button the tone only, with no line (entry `interaction-states`, the exception).
- Pressed: a 10 percent layer of `fg` and a scale of 0.98; disabled: 0.5, not clickable, skipped by the keys.
- Icon style: outlined, weight 300 (entry `icon-style`); the glyph is 14.
- Radius: a control in a notch card has radius 6, in a window 4 (entry `radius`), like the text button.
- A thing that must say what it does has a tooltip (entry `tooltip`: an icon-only control always has one, below first, 500 ms).

### Questions, in the order to prototype (one per prototype)

1. **Rest look**: no fill (today) or filled like the text button (`softDeep`), and what the main action looks like (the `emphasis` gradient goes).
2. **Tones**: which of muted, accent, fg, danger, success stay, and what each is for (a danger icon button, like the text one, arms first?).
3. **Toggled**: the on state of an icon button (a mute, a pin): `softAccent` fill, or the line language, or the accent glyph.
4. **Glyph size** (the open `icon size` item: 14 or 15, 16 in the bars).

### What the systems say (one search today, partial)

Material 3 has four icon buttons: **standard** (a transparent background, the lowest emphasis, "the parent surface shows through"), **filled** (the highest emphasis), **filled tonal** (medium, a tinted container) and **outlined** (medium, a border); the standard one is the default and is for compact needs such as a toolbar or an image list; the touch target stays 48 even when the icon is smaller. Not searched: Fluent's subtle button, GNOME's flat button, Apple's toolbar buttons (from memory, borderless; not verified).

### Not verified

- Fluent, GNOME and Apple; how a row of filled icon buttons reads next to text buttons in our cards; the contrast of the muted glyph on `softDeep` (`fgMuted` is 5.7 on the card in dark, 5.98 in light since the 0.68 change; on `softDeep` 5.45 in light).

### Sources

- Android, [IconButton](https://developer.android.com/reference/kotlin/androidx/compose/material3/IconButton.composable), [FilledTonalIconButton](https://developer.android.com/reference/kotlin/androidx/compose/material3/FilledTonalIconButton.composable); Flutter, [IconButton](https://api.flutter.dev/flutter/material/IconButton-class.html); Expo, [IconButton](https://docs.expo.dev/versions/v59.0.0/sdk/ui/jetpack-compose/iconbutton/)

## Round 2 (2026-12-22): decision on the rest look, B

The user chose **B**: an icon button rests **filled**, a `softDeep` tone behind the glyph, like the text button (not no fill, not a filled main action). The prototype and its specimen were deleted. Written as the draft entry `controls/icon-button.md`, the component `UiIconButton` (26 or 30, radius 6, the states and the tooltip of the decided entries) and the specimen `IconButtons`. What it costs: a row of icon buttons is a row of tiles that competes with the text next to it, and a filled button no longer tells which one is the main action (the `emphasis` gradient is dropped with no replacement until the tones and the main action are decided); a muted glyph on `softDeep` is 5.45:1 in light, 6.7 in dark (above 4.5, measured for the notice). The kit's `NotchIconButton` (45 uses, no fill, 32 high) changes on migration.

## Round 3 (2026-12-22): the tones and the main action, what the code means by them

The two open questions are one: the tones and the `emphasis` fill say the same thing ("this is the action"). The census of the 45 uses (roles, read from the code) gives five roles:

| Role | Where (examples) | Today |
| --- | --- | --- |
| **main action** | add an event or a place (`plus`), play or launch an app, confirm (`check`) in the studio and the event form, connect the VPN (`bolt`), the weather's add or refresh | `tone: accent` with `emphasis` (the gradient): 11 uses |
| **destructive** | delete (`trash`), stop a service (`stop`), disconnect the VPN (`power`) | `tone: danger`; in the services list `toggled` is used as the **armed** state of arm-then-confirm |
| **start** | start a stopped service (`play_arrow`) | `tone: success`: 1 use |
| **highlighted secondary** | restart a service, refresh while loading, the Wi-Fi scan | `tone: accent` without emphasis: about 7 uses (some with `toggled`: an on state) |
| **stronger neutral** | the plus in the launcher | `tone: fg`: 2 uses |
| neutral | chevrons, close, refresh, settings, terminal | muted (the rest) |

The text button already has kinds: neutral, **primary** (the one filled accent action of a view), **danger** (a red label, arms first, then the soft danger fill). The icon button can copy them (a filled accent for the main action, a danger glyph that arms) or keep the tones as glyph colours only.

Contrast of the glyph on the `softDeep` fill (measured, `lomo uidb contrast "icon button"`, Ocean dark and light): muted 7.97 and 5.45; accent 10.46 and **4.29** (Ember light 4.04); success 9.70 and **3.73**; danger 8.60 and 5.32. A glyph is non-text and needs 3:1, which all pass; none reaches 4.5 for accent and success in light. The accent fill with an `accentFg` glyph is 11.20 dark and 5.28 light (measured for the switch).

Candidates, on one strip with the roles above (neutral, a main action, a service row with highlighted, destructive and start buttons, and a VPN row): **A: like the text button** (neutral; **primary** = accent fill with the `accentFg` glyph; **danger** = a red glyph that arms first; no success, no accent glyph: a start button is neutral, a highlighted secondary is neutral); **B: A plus the soft tones** (also an accent glyph for the highlighted secondary and a green glyph for start, with no fill); **C: tones only, no fill** (every role is a glyph colour on the neutral `softDeep` fill: main = accent glyph, danger, success, highlighted = accent too; nothing is filled). Costs: A drops two tones in use (7 and 1 uses go neutral) but keeps one language with the button; B keeps every role and has five looks (neutral, primary, danger, accent, success) against the button's three; C is the quietest but the main action is only a coloured glyph (4.29:1 in light), no stronger than a highlighted secondary.

### Not verified in round 3

- Fluent, GNOME and Apple on tinted icon buttons; whether a green start glyph is read as "start" or as "OK" (a colour-only meaning: the tooltip carries the name).
- The danger arm state on an icon button (a tile that turns `softDanger` for the second press) is not drawn in the prototype beyond one armed example.

## Round 4 (2026-12-22): decision on the tones and the main action, C

The user chose **C**: the glyph colour only, nothing filled. The tones are `muted` (default), `accent` (the main action and a highlighted one), `danger` and `success`; the fill at rest is always `softDeep`; the main action is an accent glyph. The prototype and its specimen were deleted. Put into the entry `icon-button`, the component `UiIconButton` (`tone`, and `armed` for the danger tile that arms first) and the specimen `IconButtons` (the accent add, a service row with accent, an armed danger and success). What it costs: the main action is no longer louder than a highlighted secondary (both are an accent glyph, 4.29:1 on the fill in light, 3:1 is the bar for a glyph); the `fg` tone (2 uses) goes; the 11 uses of `emphasis` become a plain accent glyph and lose their gradient; the two accent roles (main and highlighted) cannot be told apart by look, so a view with both has to tell them by position and by the tooltip. Open: the toggled (on) state and the glyph size.

## Round 5 (2026-12-22): research for the toggled (on) state

What the code means by `toggled` (6 uses outside the kit): a **view state that is on or off**: the sidebar is open, the process list is grouped, the Wi-Fi radio is on, the Wi-Fi scan is running; a seventh use (the armed state of a destructive action) is now `armed`. Today it is a `softAccent` fill with the glyph in accent, on a button with no fill at rest.

The question comes from the last decisions: the rest is now a `softDeep` fill and the **accent tone is already a glyph in accent** (the main action), so an on button with only an accent glyph would be taken for a main action. Research (one search, partial): Material's icon toggle button changes the container and the colour with the state (the filled one is primary with on-primary content when selected and a surface-variant when not; the tonal one switches between primary and tonal colours), and its guide shows a toggle that also changes the glyph (outlined to filled), a cue that is not colour alone. Not found: Fluent's checked toggle and `aria-pressed` guidance.

Candidates, on one strip of five (menu on, group off, an accent-tone add, search the current item, settings): **A: today** (`softAccent` fill, accent glyph); **B: filled accent** (an accent fill with the `accentFg` glyph, Material's filled selected); **C: the line language** (the accent glyph and a 2px accent line, 14 wide, at the bottom edge, like the selected tab; the fill stays `softDeep`); **D: A and the line** (`softAccent` fill, accent glyph and the 2px line). Costs: A is told apart from the accent tone by the fill (1.37:1 on the card, a tone) and has no mark beyond colour; B is the loudest thing on the strip (louder than the main action, which has no fill) and takes the accent the main action gave up; C leaves the fill alone and is told by the line (9.85:1 in dark) but a line at the bottom edge of a 26 tile is close to the label of a tab; D has the most signals and the heaviest look. The glyph shape (outlined to filled) is not a candidate: the icon style entry keeps outlined only.

### Not verified in round 5

- Fluent and ARIA; the contrast of `softAccent` against `softDeep` (a tone against a tone).

## Round 6 (2026-12-22): decision on the on state, D

The user chose **D**: an icon button that is on has a **`softAccent` fill, the glyph in accent and a 2px accent line, 14 wide, at the bottom edge** (today's fill plus the line of the selected tab). The prototype and its specimen were deleted. Put into the entry, the component (`on: true`) and the specimen (the sidebar button and the Wi-Fi radio are on). What it costs: it is the heaviest of the four (three signals); the line sits at the bottom edge of a 26 high tile like the selected tab's line under its label (both are accent lines, one under a tile, one under a word); when the on button is the current item the `softHover` tone replaces the soft accent fill, so only the glyph and the line say it is on; the uses of `toggled` become `on` and the armed ones `armed` on migration. Open: the glyph size.

## Round 7 (2026-12-22): the line is withdrawn from the on state

The user withdrew part of the choice of round 6: the 2px accent line at the bottom edge looks too much like the line of the selected tab, so it goes. The on state is **a `softAccent` fill and the glyph in accent**, with no line (option A of the on-state prototype, today's look). The component and the entry are changed. What it costs: the on state has two signals, both colour (a tone and a glyph colour) and no mark that does not depend on colour; it is told from the main action (an accent glyph on the neutral fill) only by the fill, a 1.37:1 tone against the card; when the on button is the current item the hover tone replaces the fill and only the accent glyph is left to say it is on. Colour alone is a known weak point (the on-state sources and the Android guidance say to add a mark); if it proves too little in use it comes back as a question.
