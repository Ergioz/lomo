# Research: the boundary between a tab and a segmented control: where our code uses each, what the systems say, and the rule to prototype (living document, one section per round).

Feeds the usage rules of the entries `tab` and (to come) the segmented control, and unblocks the split of the pill (`pill.md`). Nothing here is a rule until the user adopts it. The rule written in the `tab` entry ("a tab moves between parallel views of the same thing, a segmented control chooses a mode of one setting") was written by us and is judged too coarse by the user: it needs a closer look.

## Round 1 (2026-12-22): where we use each, what the systems say, and the three cases that do not fit

### Our code

The segmented control (`NotchSegmentedControl`, track 30 decided) is used in 10 places in the notch. Read by what the choice does:

| Where | Segments | What choosing does | Reading |
| --- | --- | --- | --- |
| Theme panel | Dark, Light | the theme mode | a mode of one setting |
| Theme Studio | Edit Dark, Edit Light | what is being edited | a mode |
| Theme Studio | Soft, Std, High | the contrast | a setting |
| Night / Paper | Sepia, E-Ink | the filter style | a setting |
| Focus rules | Auto, Manual | when the timer ends | a setting |
| Screen time | Day, Week | the time range of the same chart | a range of one view |
| Launcher | grid, list (icons) | how the same apps are shown | a presentation of one view |
| **Calendar** | Agenda, Day, Tasks | a different content below | **a view switch** |
| **Focus** | History, Rules | a different page below (stats, then settings) | **a view switch** |
| **Weather** | Now, Hourly, 7 days | a different content below | **a view switch** |

Seven are clearly modes or settings; **three swap the whole content below** and are the ambiguous ones. The panels' own tabs (Today, Wellbeing, Launcher; Power, Control, Monitor) are the header icon tabs, not segmented controls.

### What the systems say

- **Apple HIG**: a segmented control is for closely related choices that affect an object, a state or a view, and it is still suggested for switching views in a toolbar or an inspector pane; a tab view presents several mutually exclusive content panes in one area of the main window; more than six tabs in a tab view are discouraged, and a pop-up button menu is the alternative (corrected on 2026-12-22, round 2: the first reading said a segmented control).
- **Material**: a segmented button has two scenarios, secondary tabs under a primary tab set, and a view switcher (two documentation views).
- **Design systems** (Cognite, Toyota): larger content sections or page-scale switching use tabs; a single on or off setting takes a switch, not a segmented control.
- **Not found**: NN/g's tabs against toggles and GNOME's view switcher against linked toggle buttons (the search did not return them).

So the line is **not** "view or mode": the systems use a segmented control as a compact, local, secondary switcher (a toolbar, an inspector, a sub-area) and tabs for primary, page-scale navigation. Scope and size decide as much as meaning.

### The rule to test, on the three ambiguous cases

Two rules that give different answers for Calendar, Focus and Weather:
- **Rule A, by scope**: tabs are the main views of a panel or window (the header); anything inside a panel, even a view switch, is a segmented control. The three cases stay segmented (as today).
- **Rule B, by meaning**: whatever swaps the whole content below is a tab, anywhere; a segmented control only changes how or what range one thing is shown, or a setting. The three cases become tabs; Day, Week and Grid, List stay segmented.

### Not verified in round 1

- The count of tabs and segmented controls in Obsidian, LibreWolf and Thunar; the NN/g and GNOME guidance; whether the three cases look better as tabs at the width of a notch panel (the prototype shows it).

## Sources

- Apple, [Segmented controls](https://developer.apple.com/design/human-interface-guidelines/segmented-controls.md), [Tab views](https://developer.apple.com/design/human-interface-guidelines/tab-views.md); Ubuntu, [Segmented control](https://discourse.ubuntu.com/t/segmented-control/26835); Cognite, [Segmented control](https://docs.cognite.com/aura-design-system/primitives/segmented-control); Toyota, [Segmented control](https://dx-playbook-prev.toyota-europe.com/cds/components/forms/segmented-control-pages/design/)

## Round 2 (2026-12-22): how Apple draws the line, read from the excerpts of its guidelines

The user asked how Apple handles the difference, to say whether it suits them. Read from the excerpts the searches returned (the full current pages were not read):

- **Segmented control** (macOS and iOS): "closely related choices that affect an object, state, or view"; the example is an inspector where people choose **one or more** attributes to apply to a selection (so a segmented control may be multiple choice); it is also suggested to **switch views in a toolbar or an inspector pane**; use it when grouping the functions or showing the selection clearly matters, because it keeps its grouping at any size and place; do not put other focusable elements close to it, because its segments are **selected when the focus moves to them, not when clicked**. The 2010 iPhone guidelines limited it to five or fewer segments (legacy, not found in the current page).
- **Tab view** (macOS): several mutually exclusive content panes in one area, for closely related areas of content; **avoid more than six tabs**, a pop-up button menu being the alternative. **Tab bar** (iOS and iPadOS): top-level navigation of the app, about five to seven tabs (a looser limit); not available on macOS, where the tab view does the same job.
- **So Apple's line is scope and place**, not "view or mode": tabs (view or bar) are for the content panes of the main area and the top-level sections; a segmented control is the compact local control for a toolbar or an inspector, for an attribute or a view of the selected thing, with few segments.

Against our three ambiguous cases: Focus, Calendar and Weather are sub-views inside a panel, which in Apple's terms is closer to an inspector pane than to the main window, so the segmented control (the "by scope" rule) is what Apple would use there. Two Apple points also touch the next questions: a segmented control may allow **several segments on at once** (the multiple choice of the days of the week), and its **keyboard focus selects the segment** (with our rule "hover and focus look the same", the focus on a segment would also select it: to decide).

Not verified in round 2: the full current pages (excerpts only), the current segment-count limit, and how Apple treats the same case in a watch or a small panel.

### Sources for round 2

- Apple, [Segmented controls](https://developer.apple.com/design/human-interface-guidelines/segmented-controls), [Tab views](https://developer.apple.com/design/human-interface-guidelines/tab-views), [Tab bars](https://developer.apple.com/design/human-interface-guidelines/tab-bars); 2010 iPhone HIG, [archive copy](https://aresluna.org/ui-style-guides/Apple%20iPhone/iPhone%20Human%20Interface%20Guidelines%20(2010-08).pdf)

## Round 3 (2026-12-22): the three things as prototypes (asked by the user to see them)

The user asked to see the points of the Apple reading as prototypes. Three separate prototypes, each with one question, none decided yet:

1. **Tab or segmented, in the context of a panel**: the three view switches inside panels that have their main icon tabs in the header: a segmented control under the title (Apple's scope model) or a second row of tabs (the meaning model).
2. **The multiple choice** (the days of the week): one segmented track with several segments on (Apple; Material has a multi-select segmented button for two to five items) or seven separate toggle buttons (Material says chips beyond five). Research of today: Material's multi-select segmented button and the five-item limit; the ARIA radio and tab keyboard patterns were not returned by the search.
3. **The keyboard on a segmented control**: the arrow selects the segment it reaches (Apple), or moves the current item and Enter or Space selects (our tab). Both controls work in the prototype.

### Not verified in round 3

- The ARIA Authoring Practices for radio groups (arrows move focus and check) and for tabs (automatic against manual activation): not returned by the search, to read before deciding the keyboard question.

### Sources for round 3

- Android, [Segmented button (Compose)](https://developer.android.com/develop/ui/compose/components/segmented-button)

## Round 4 (2026-12-22): decisions on the three prototypes

The user chose:

1. **By meaning**: wherever choosing swaps the whole content below, it is a **tab**, even inside a panel that has its own main tabs in the header (two rows of tabs are allowed). Focus (History, Rules), Calendar (Agenda, Day, Tasks) and Weather (Now, Hourly, 7 days) become tabs. A **segmented control** is for a setting, a mode, or how or in what range one thing is shown (Dark and Light, contrast, Auto and Manual, Sepia and E-Ink, Day and Week, grid and list). This is **not** Apple's model (scope and place): it is our own, chosen on the prototype.
2. **The multiple choice is a segmented track with several segments on** (A): one track of 30, segments of 24, each segment toggles on its own (the days of the week); the single choice is the same control with one segment on at a time.
3. **The keyboard moves, Enter or Space selects** (B), as in the tab: the arrow moves the current item, it does not select. For a segmented control with an immediate effect this is the safer one; it differs from Apple.

The prototypes and specimens were deleted. Written to the entry `tab` (the usage rule) and to a new entry `segmented-control`; the real component `UiSegmented` was added and the window's top bar now uses it for Dark and Light and for the sample themes.

## Round 5 (2026-12-22): the current item on a selected segment

The user noticed a divergence in the segmented control: the current item (the pointer over it, or the keys on it) shows a 1px accent line under the label, but **the line is not drawn on the selected segment**, so when the pointer is over the selected one nothing happens. The tab does not have the gap: its selected tab has the 2px line always and the pill when it is also the current item. The rule of the entry `interaction-states` is that the current item always shows its marker, so this is a case the rule was not applied to. Research (today): the older Material guidance on states says only one state layer is shown at a time and lists hover in combination with selected, focused and pressed as a defined case; the Flutter generator of the Material 3 segmented button has a separate token for the selected-hover state, so the selected segment has its own hover look (the opacity was not confirmed).

Candidates (the current item on the selected segment; the current item on an unselected one is unchanged: the tone and the line): **A: the 1px line** under the label on top of the selected fill. **B: a stronger accent fill** (`softAccentFill`), no line. **C: both**. The prototype shows, for each, a control with the pointer on an unselected segment and one with the pointer on the selected segment.

## Round 6 (2026-12-22): decision, a stronger fill on the selected segment (B)

The user chose **B**: when the pointer or the keys are on a segment that is already selected, its fill becomes the stronger `softAccentFill` (no line). The prototype was deleted; `UiSegmented` has `currentOnSelected: "fill"` as its default. Measured, and said plainly: the two accent fills are **1.36:1 apart in the dark Ocean palette and 1.16:1 in the light one**, well below the 3:1 that the interaction-states rule asks of a marker; the line (A, 9.85:1) or both (C) would have met it. It is recorded as an accepted exception in the entries `segmented-control` and `interaction-states`, with the reason (the selected segment already has an accent semibold label), and a note to revisit if keyboard users lose their place.

## Round 7 (2026-12-22): no line under a segment, and none under a button

The user asked that the current item of the segmented control **not show the 1px line under the text**, and the same for the buttons. Taken as: the current item of a segment and of a button is the tone only (the selected segment keeps its stronger fill, round 6). The line stays on the tab and on the row. `UiSegmented` and `UiButton` no longer draw it; the entries `segmented-control`, `button` and `interaction-states` say so. Said plainly: a tone alone is **1.19:1 (dark) and 1.05:1 (light)** against the `softDeep` it sits on, far from the 3:1 that the interaction-states rule asks of a marker, so a keyboard user has only a faint cue on these two atoms; it is recorded as an accepted exception, with a note to revisit if they lose their place. A middle way, if it comes to that, is a visible marker for the keyboard only (not the pointer), which would reopen the one-look rule: not proposed unless asked.

## Round 8 (2026-12-22): a prototype for the keyboard cue on a segment and a button

The user asked that the consequence of round 7 (the current item of a segment and of a button is a tone only, 1.19:1 dark and 1.05:1 light against the track) be seen in a prototype, not only stated. One question: **how does a keyboard user see where they are on a segment or a button, now that the line is gone?**

Research of today (MDN, web.dev, W3C technique C45): the web separates the two inputs with `:focus-visible`, which draws a strong ring **only when the keyboard is being used** (a mouse click on a button or a link does not match it), and W3C recommends it so keyboard users get a strong indicator without forcing one on pointer users, with a plain `:focus` style as a fallback. The heuristic is not specified and differs between browsers. That is the common answer to the pointer against keyboard difference, and it would reopen our rule "one look for both".

Measured, on the Ocean palettes: the tone that reaches 3:1 against the `softDeep` it sits on is a mix of **36% foreground in dark and 48% in light**: a strong grey patch.

Candidates, each shown on a segmented control and on three buttons, once with the pointer on the second item and once with the keys on the second item: **A: as decided**, the `softHover` tone for both inputs (1.19:1 dark). **B: a tone strong enough for 3:1**, for both inputs (one look kept, a heavy patch). **C: the same tone for the pointer, and for the keys the tone plus a 2-device-pixel ring in the accent at half strength** (the flat ring of tab research round 20, 3.2:1): two looks, as `:focus-visible`. **D: the same tone for the pointer, and for the keys the tone plus the 1px accent line under the label** (the line language, keyboard only).

### Not verified in round 8

- How the strong tone looks on the other themes; whether the keyboard-only ring conflicts with the decision of one look for the pointer and the keys (it does by design: B keeps it, C and D give it up for the keyboard).

### Sources for round 8

- MDN, [:focus-visible](https://developer.mozilla.org/docs/Web/CSS/:focus-visible); web.dev, [Style focus](https://web.dev/articles/style-focus); W3C, [Technique C45](https://www.w3.org/WAI/WCAG22/Techniques/css/C45)

## Round 9 (2026-12-22): decision, the faint tone stays (A)

After seeing the four candidates, the user chose **A**: the current item of a segment and of a button stays the soft tone (`softHover`), for the pointer and for the keys, with no line, no ring and no stronger tone. The prototype was deleted. No component changed. The exception to the 3:1 rule is now an informed choice (seen against a 3:1 tone, a keyboard-only ring and a keyboard-only line), recorded as confirmed in the entries `interaction-states`, `segmented-control` and `button`; the note to revisit it if keyboard users lose their place stays.

## Round 10 (2026-12-22): a correction from the measuring tool

Measured with `lomo uidb contrast` (the real tokens of the three sample themes): the tone of the current item (`softHover`) against the `softDeep` track is **1.19:1 in dark and 1.15:1 in light** (round 7 said 1.05 in light, a hand-calculation error). The selected segment's current fill (1.36 dark, 1.16 light) and the accent line (9.85 dark, 5.0 to 5.3 light) were right. New finding: the **accent label on the selected segment's fill is 4.1 to 4.3:1 in light**, just under 4.5 for small text; and a flat accent ring at half strength on the pill would have been **2.0 to 2.1:1 in light**, below 3:1, so it was never a safe candidate in light. The entries `segmented-control` and `interaction-states` now say 1.15.
