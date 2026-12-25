# Research: the button (a text action; first the small one of 26 that replaces the pill's actions): what the code has, what the systems say, and the questions to prototype one by one (living document, one section per round).

Feeds the future `button` entry. Nothing here is a rule until the user adopts it. Decided and to follow: the size scale (30 default, 26 dense), the interaction states (one look for the pointer and the keys: a soft tone and a 1px accent line under the label), the radius rule (control in a notch card: card 12, padding 6, radius 6), the notice and the segmented control (the other jobs of the pill).

## Round 1 (2026-12-22): census, systems, the list of doubts

### What our code has

- `NotchButton` (shared): 32 high, radius 10, content width + 28, three kinds: `neutral` (a `softCard` fill with a 1px outline, secondary actions), `soft` (the `softAccent` fill, in-bar actions) and `primary` (the accent fill, the single main action of a view); focus a 1.5px ring.
- The pill used as an action: about 20 uses in the notch (Cancel, Skip break, Stop, +1 min, Save DNS, Forget, Open, Scan, Fastest in..., Back, Apps, Trust, Block): 22 or 24 high, radius 8, a `softCard` or `softDeep` fill, a 10px label, danger and success tones on a few.
- Obsidian and Thunar draw their own buttons (CSS), 30 or 32 high.

So a small text action exists in two looks today (the pill and the neutral button), at three heights (22, 24, 32), with a hairline outline on one of them that the kit removed elsewhere.

### What the systems say (searches of today; the Material and Fluent pages by excerpt)

- **Material 3**: five types by emphasis: filled (primary action), filled tonal (medium), outlined (medium, a border and no fill), text (no background and no border, low emphasis such as links), and elevated.
- **Fluent 2**: five appearances: primary, secondary (the default), outline, subtle (blends into the background until hovered or focused), transparent; its usage guidance says that when there are many minor actions the outline, subtle or transparent appearances should be used on all of them to avoid a busy layout, and that a secondary action must not weigh as much as the primary one.
- **Weight rule**: one filled button per page, modal or form (Elastic); text buttons are the lowest emphasis (JetBrains); for several equal actions the systems disagree (Volvo: text buttons; Workday: secondary buttons).
- **Ghost buttons** (no fill, no border): secondary sources attribute to Nielsen Norman a critique (legibility, they do not look clickable); CXL's own small tests had about 20% fewer clicks and about a second more to click on the ghost variant, with the caveat that it depends on context: a ghost secondary next to a strong primary can even help the primary.
- **Not found**: the NN/g article itself; Apple's and GNOME's way (GNOME has flat and raised buttons).

### The doubts, in the order to ask them (one prototype each, one at a time)

1. **The rest look of the secondary small button**: filled, ghost, or soft accent.
2. **The kinds beside it**: the primary (the one filled accent action) and the danger (Forget, Block, Reboot), and when each is used.
3. **A button with an icon**: icon and text, or text only; the icon-only action is the icon button (its own entry).
4. **The padding and the width** (squish): the horizontal padding of a 26 and a 30 button.
5. **The other states**: pressed, busy, disabled.

### Not verified in round 1

- The exact count of actions per height; the NN/g text; the other sample themes and the light palettes.

## Sources

- Android, [Buttons (Compose, Material 3)](https://developer.android.com/develop/ui/compose/components/button); Fluent 2, [Button](https://fluent2.microsoft.design/components/web/react/button/usage); CXL, [Ghost buttons](https://cxl.com/ghost-buttons/); Smashing, [Ghost button design](https://www.smashingmagazine.com/2018/01/ghost-button-design/); Elastic, [Button guidelines](https://eui.elastic.co/docs/components/navigation/buttons/guidelines); Volvo, [Button usage](https://designsystem.volvocars.com/web/components/button/usage/); Workday, [Button](https://canvas.workday.com/v8/components/buttons/button); JetBrains, [Ring UI button](https://jetbrains.com/help/ring-ui/button.html)

## Round 2 (2026-12-22): decision on doubt 1, a filled secondary

The user chose **A**: the secondary small button rests **filled**: the `softDeep` tone behind the label, the label in `fg`, 26 high, radius 6 in a notch card, no outline. The current item (pointer or keys) is the `softHover` tone with a 1px accent line under the label, as the interaction-states entry says. The prototype was deleted. Written: the entry `button` (draft: the kinds, the icon, the padding and the states are still open) and the real component `objects/uidb/qml/ui/UiButton.qml` (neutral and primary kinds, 26 dense or 30, the padding 12 provisional), with the specimen `ButtonRow`. Next: the primary and the danger kinds.

## Round 3 (2026-12-22): research for doubt 2, the danger button

The primary kind is the accent fill of today and stays as written in the entry (the one filled accent action of a view). What is open is the **danger** kind: Forget, Block, Reboot, Kill, Quit. Our kit already has a flow for irreversible actions (`NotchArm`): the first press **arms** the action (the label turns into "Forget?"), the second confirms, any other key or the pointer leaving cancels. So the danger look matters at two moments: at rest and when armed.

Research (one search today, mostly secondary sources; GNOME's destructive style class was not returned):

- **Apple HIG**: a destructive role for buttons that can lose data, drawn in the system red; in an alert the destructive button is red **text**; do not give the primary role to a destructive button, even when it is the likeliest choice, because a prominent button gets pressed without being read.
- **Red text or filled red**: not consistent. A secondary summary of Apple says the final confirmation is a filled red button (conflicts with Apple's own alert); UX Movement says outside a confirmation screen the destructive action should be a plain red label, because there you do not want to call attention to it, and on a confirmation screen you want all the attention; Red Hat makes the danger button the most prominent, mostly in dialogs.
- **Cautions**: white text on red can fail contrast; red is indistinguishable for some colour-blind people, so the label must carry the meaning; overusing destructive buttons desensitises.

Measured contrast of the danger label (approximate danger colours of the Ocean sample palettes; the shell derives its own): dark: on `softDeep` 8.6:1, on `softDanger` 6.6:1, on `softDangerFill` 4.75:1; light: on `softDeep` 5.9:1, on `softDanger` 5.6:1, on `softDangerFill` **4.35:1** (under 4.5 for small text).

Candidates, each shown at rest and after the first press (armed, label "Forget?"): **A: a red label on the neutral fill** at rest; armed: the `softDanger` fill. **B: the `softDanger` fill and a red label always**; armed: the stronger `softDangerFill`. **C: neutral at rest, as any other button**; the danger appears only when armed (`softDangerFill`, red label "Forget?"): it shows only when it matters.

### Not verified in round 3

- GNOME's destructive style; the exact danger colours of the other themes; a source on red appearing only when armed (it is our own idea, close to Apple's "confirmation" case).

### Sources for round 3

- Apple, [Buttons](https://developer.apple.com/design/human-interface-guidelines/buttons.md); UX Movement, [Destructive actions](https://uxmovement.com/buttons/how-to-design-destructive-actions-to-prevent-data-loss/); Red Hat, [Button guidelines](https://ux.redhat.com/elements/button/guidelines); SSW, [Destructive button UI](https://www.ssw.com.au/rules/destructive-button-ui-ux); DubBot, [Destructive buttons and accessibility](https://dubbot.com/dubblog/2025/designing-destructive-buttons-balancing-function-and-accessibility.html)

## Round 4 (2026-12-22): decision on doubt 2, the danger kind: a red label at rest (A)

The user chose **A**: a danger button rests as a **red label on the neutral fill** (`softDeep`, the label in the danger colour); when **armed** (after the first press, the label "Forget?") it takes the `softDanger` fill with the red label. The prototype was deleted. Contrast (approximate danger colour of the Ocean samples): rest 8.6:1 dark, 5.9:1 light; armed 6.6:1 dark, 5.6:1 light. `UiButton` has `danger` and `armed` properties; the entry `button` says it. Still open: the icon, the padding (squish), the pressed, busy and disabled states.

## Round 5 (2026-12-22): a correction from the measuring tool

Measured with `lomo uidb contrast`: the danger label on the neutral button fill is **8.6:1 in dark and 5.3:1 in light** (round 3 said 5.9 in light), on the soft armed fill 6.6 and 5.6, on the strong armed fill 4.75 and 4.35 (those two were right). Nothing in the decision changes.

## Round 6 (2026-12-22): the padding and the icon form, two questions, the padding first

Two open doubts of the entry, in order: the horizontal **padding** (12 is provisional) and the **icon**. The icon waits for the padding, because an icon changes the padding on its side.

Census of our code: `NotchButton` has 8 uses and none with an icon (the gallery draws two); `NotchPill` has 54, 12 of them with an icon, and almost all of those are icon-only controls or states (On, Off, Visible, Hidden): the only action that has an icon and a label is **Scan** (a refresh glyph) in the Bluetooth list. So the icon form has one real case today, and the padding touches every button.

Padding: round 28 of `tab.md` already collected what the systems say (Material 16 on each side of a text button, Adwaita 16 and a narrower 10 for the stack switcher, a rule of thumb of twice the vertical padding, 6 here). On our spacing list the horizontal paddings available are 8, 12 and 16. The tab took 8 (no fill, text + 16); a filled button is a bigger shape and has a fill that shows the edges.

Web for the icon (one standard search, thin): Compose Material 3 exposes a spacing between icon and text and a separate content padding for a button that has an icon (so the padding on the icon side is smaller in Material); no pixel values were returned, and Fluent returned nothing. The sizes are not confirmed.

Candidates for the padding (one question, labels as in a Bluetooth block): **A: 8**, **B: 12** (today), **C: 16**. Costs: A is as tight as the tab and a short label becomes a small square-ish shape; B is the code's value and has no source but the twofold squish; C is the systems' figure but a row with two buttons takes 16 px more each, and a 360 panel has little room at the right.

### Not verified in round 6

- The exact Material 3 and Fluent 2 paddings and icon gaps (only the API names were found); how the padding looks at scale 1.25 on the laptop.

### Sources for round 6

- Android, [ButtonDefaults (Compose Material 3)](https://developer.android.com/reference/kotlin/androidx/compose/material3/ButtonDefaults); Jetpack Compose Material 3, [ButtonWithIconContentPadding](https://kotlinlang.org/api/compose-multiplatform/material3/androidx.compose.material3/-button-defaults/-button-with-icon-content-padding.html)

## Round 7 (2026-12-22): decision on the padding, A

The user chose **A**: **8 on each side**, so a text button is its label plus 16, the same as a tab. The prototype and its specimen were deleted; `UiButton` has `hPad: 8`. What it costs: a short label ("Trust", "Pair") makes a button not much wider than tall (about 44 x 26), which the prototype showed and the user accepted; it is 4 px less each side than today's `UiButton` default (12) and 6 less than `NotchButton` (content + 28); the systems' 16 was not followed. The icon form is next, and its padding on the icon side is a question of its own.

## Round 8 (2026-12-23): is there a main action, and how is it drawn

The user asked for the kinds of button (flagged 2026-12-23: the primary, the accent fill, was copied from the code and chosen by nobody; the icon button entry says nothing is filled with the accent).

Census of our code: **no panel of the notch uses `NotchButton`** (its 8 uses are the gallery); the real actions are `NotchPill` (Cancel, Skip break, Save DNS, Open, Scan, Forget, Trust, Block...), neutral or danger, **none drawn with an accent fill**. The accent fill exists in the gallery's `primary` kind and, in windows, as the stock suggested button of Thunar (the blue help button, queue item T8) and the Obsidian dialogs. So the shell has no main action today; the case is the window dialogs and any panel form that will have one (Theme Studio's Save).

Web (one standard search, consistent): one main (primary, prominent) action per view or form: Apple's HIG (one or two prominent buttons per view), Visa (one per screen), Elastic (one filled button per layout), Cognite ("if you have two, one is wrong"); the primary is the filled one; SAP has an intermediate neutral tier; do not pair a destructive button with a primary (HubSpot). No source defines a tonal tier as its own. So the systems say a main action is usually **filled**, and that its job is to stand out from the neutral ones.

Contrast (`lomo uidb contrast`, Ocean dark / light): the accent label on the neutral button fill 10.46 / 4.29, `accentFg` on the accent fill 11.20 / 5.28, the accent label on `softAccent` 7.18 / 4.33. A label of 11px needs 4.5: the label forms are under it in light (the same measure the icon button accepted for a glyph, which needs only 3).

Candidates (one question; everything else follows the entries): **A: an accent label on the neutral fill** (no new kind; the icon button's rule); **B: the accent fill** (today's `primary`; the standard in the systems); **C: the soft accent fill with an accent label** (the fill of the icon button's on state). Costs: A is the quietest and the only one that follows the icon button, but a main action and a plain button differ by colour only, and the label is under 4.5 in light; B stands out the most and adds the one solid accent fill to the interface (against the icon button's "nothing is filled"), and loud in a panel full of soft fills; C reuses a decided fill but it is also the look of an *on* state (a tile, a toggled icon button), so a main action could be read as a state.

### Not verified in round 8

- What Material 3 and Fluent 2 pages say today (the search returned other systems); how the accent fill reads on the Ember and Forest themes (contrast measured only for the labels above, and the table has all six).

### Sources for round 8

- Apple, [Buttons](https://developer.apple.com/design/human-interface-guidelines/buttons.md); Visa, [Button usage](https://design.visa.com/components/button/usage/); Elastic, [Button guidelines](https://eui.elastic.co/docs/components/navigation/buttons/guidelines); Cognite, [Button](https://docs.cognite.com/aura-design-system/primitives/button); SAP, [Buttons usage](https://www.sap.com/design-system/fiori-design-ios/v24-12/components/buttons/usage); HubSpot, [Button patterns](https://developers.hubspot.com/docs/apps/developer-platform/add-features/ui-extensions/ui-components/patterns/buttons.md)

## Round 9 (2026-12-23): decision on the main action, A

The user chose **A**: the main action of a view is the **neutral button with its label in accent**, no fill. The prototype and its specimen were deleted; `UiButton` has `main` instead of `primary` (the accent fill is gone from the component). What it costs: a main action and a plain button differ by colour only; the accent label on the neutral fill is 4.29:1 in light (Ocean), under 4.5 for 11px text, accepted like the same figure for the icon button's glyph; the systems' standard of a filled primary is not followed; the gallery's `primary` and `soft` kinds of `NotchButton` have no counterpart (they go at migration, with the stock blue suggested button of Thunar, queue T8, which becomes a neutral button with an accent label). Still open from the flag of 2026-12-23: the on look of the tile's well (a solid accent well copied from the code). Open for the button: the icon form and busy.

## Round 10 (2026-12-23): the icon form of the button

The user asked for the icon form (after the padding, round 7, and the main action, round 9). Census (round 6, unchanged): the only real action with an icon and a label is Scan (refresh) in the Bluetooth list; no panel draws a `NotchButton` with an icon, so there is no "today" to show except the gallery's (padding 14, gap 6). The user did not name another action, so the prototype draws Scan and a second sample of the same button.

Decided and fixed in the prototype: the icon is 16 and outlined (entries `icon-size`, `icon-style`), the button is 26 or 30 high with 8 at the label side (round 7), the glyph takes the colour of the label (a choice of mine for the prototype, not decided: the icon button's glyph is `fgMuted` at rest; to ask if it matters). Icon at the right was left out: no case has one (a chevron or a menu mark would be one, not drawn in advance).

Web: nothing new; round 6 found only that Compose Material 3 has a smaller content padding for a button with an icon and a spacing between the two, with no numbers. So the candidates rest on our spacing list (3, 4, 6, 8, 12): **A: 8 at both sides, gap 4** (symmetric); **B: 6 at the icon side, gap 4** (the optical correction); **C: 8 and a gap of 6**. The difference is at most 4 px of width, so the prototype magnifies the buttons three times. Costs: A is the simplest and has one padding; B needs a second padding value for a button (6 on the icon side); C makes the button the widest.

### Not verified in round 10

- The exact Material 3 numbers for the icon side and the gap; whether the glyph should be `fgMuted` like the icon button's at rest.

## Round 11 (2026-12-23): decision on the icon form, B

The user chose **B**: a button with an icon has the 16 glyph at the left of the label, **6 at the icon side**, **a gap of 4** and 8 at the label side. The prototype and its specimen were deleted; `UiButton` has `icon`, `iconPad: 6` and `iconGap: 4` (the temporary comment of the prototype is gone), and the specimen `ButtonRow` shows Scan. What it costs: a second padding value for a button (6 beside the 8), not on the tab's or the text button's rule; the glyph takes the label's colour, which nobody chose (open: muted like the icon button's glyph?); no icon at the right; the gallery's `NotchButton` icon form (padding 14, gap 6) goes at migration. Left open for the button: busy.

## Round 12 (2026-12-23): glyph colour in a button with an icon

The user asked for a visual prototype before deciding the remaining micro-decisions. This round covers the glyph colour inside `UiButton` when `icon` is set (today `UiButton.qml` binds `glyph.color` to `label.color`; `UiIconButton` uses `fgMuted` at rest).

Web (Material 3, Fluent 2, Atlassian Design System):
- **Material 3**: leading and trailing icons share the exact same color token as the adjacent label text (`on-container` / variant text color) so the icon and text read as a single unified control.
- **Fluent 2**: button icons match the button label text color; both must maintain clear contrast against the container (4.5:1 text, 3:1 icon) across all states.
- **Atlassian Design System**: icons placed alongside text inside buttons map to text color tokens rather than muted secondary tokens, which are reserved for metadata, helper descriptions, or disabled states.

Candidates (one question; everything else follows `button`, `icon-size`, `icon-style`, `radius` and `spacing`):
- **A: matches label colour** (today's `UiButton.qml`, M3 / Fluent 2 / Atlassian rule): `fg` on neutral, `accent` on `main`, `danger` on `danger` and `armed`. Principle: icon and label form one indivisible action. Cost: slightly stronger visual weight when several icon buttons sit together.
- **B: muted glyph (`fgMuted`)** (follows `UiIconButton` at rest): the glyph uses `fgMuted` while the label keeps `fg` / `accent` / `danger`. Principle: quiet chrome, text carries the emphasis. Cost: creates a two-tone hierarchy inside one button; on `main` and `danger` buttons the icon does not match the label's semantic colour.

### Not verified in round 12

- Apple HIG and GNOME/libadwaita exact icon-in-button color tokens (not returned by this search).
- Whether `fgMuted` on `softDeep` keeps >= 3:1 contrast across all 6 sample palettes in light mode (Ocean dark/light contrast needs checking with `lomo uidb contrast` outside the sandbox).

### Sources for round 12

- Material 3, [Buttons](https://m3.material.io/components/buttons/specs)
- Microsoft Fluent 2, [Button](https://fluent2.microsoft.design/components/web/react/button/usage)
- Atlassian Design System, [Iconography / Button](https://atlassian.design/foundations/iconography/)

## Round 13 (2026-12-23): decision on glyph colour, A

The user chose **A**: the 16px outlined glyph inside a `UiButton` matches the label colour (`fg` on neutral, `accent` on `main`, `danger` on `danger` and `armed`). `UiButton.qml` already binds `glyph.color` to `label.color`, so no component change was needed. The prototype (`data/prototypes/button-icon-color.md`) and its specimen (`qml/prototypes/ButtonIconColor.qml`) were deleted, the rule is updated in `data/entries/controls/button.md`, and the backlog line is removed. What it costs: slightly stronger visual weight when several icon buttons sit together. The `button` entry has no open design question left.
