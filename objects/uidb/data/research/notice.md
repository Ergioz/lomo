# Research: the notice (a state shown in a row, not clickable: "Connected", "Trusted", "Paused"): what it is for, how it can be drawn without a capsule, and what the tones need (living document, one section per round).

Feeds the future `notice` entry. Nothing here is a rule until the user adopts it. It is one of the jobs the pill did (pill research round 1): the pill drew it as a capsule that looked like a button; the user's reading is that a notice is information, not an action, so it should not have a capsule.

## Round 1 (2026-12-22): census, systems, contrast of the tones

### What our code does

About 4 uses of `NotchPill` show a value or a state that is not clickable (a rule's value, a place name, a state), plus the state words of the toggles that the switch will replace (On, Off, Enabled, Visible) and "Connected", "Trusted" style words. The pill drew them with `softSuccess`, `softDanger` or `softAccent` fills and a label of the tone colour. In the UI database window the tier and status chips of every block (foundations, adopted) are also capsules that are not clickable.

The state of a row goes at its right edge (the decision on the list row): a switch, a value, and now the notice.

### What the systems say (one search today)

- **Colour is never enough** (Red Hat, Dynatrace, Vercel, Wayne State): a status shown by colour must also carry text, an icon or a shape; "the text has to be readable without it". A bare coloured dot is colour-only information.
- **A dot with a label** (DEHN's indicator: "a coloured dot with a text label to communicate state at a glance"; the label must describe the status without depending on colour).
- **Carbon's status indicators**: five kinds, icon, shape, badge, differential and text label; the icon kind is an icon, a shape, a meaningful colour and a descriptive label.
- **Badges are not controls**: they are not focusable and take their context from the row around them (Red Hat, eBay: `role="img"` with an `aria-label`).
- **Not found**: Primer's StateLabel and Atlassian's lozenge (the capsule kinds); Apple's and GNOME's way (a dim label).

### Contrast of the tones as plain text, on the card (measured, WCAG relative luminance)

| Tone | Dark, on `softCard` | Light, on white |
| --- | --- | --- |
| success | 9.14:1 | **4.58:1** (just passes 4.5 for small text) |
| warning | 7.99:1 | **3.66:1** (fails 4.5 for small text) |
| danger | 8.09:1 | 6.54:1 |
| muted text `fgMuted` | 7.51:1 | 6.34:1 |

So on the light palette a warning shown only as orange text of 10 or 11px does not reach the 4.5:1 that small text needs (3:1 is enough only for large text and for non-text shapes); the capsule had hidden this with a tinted background that is not better, but the label sat on it. Without a capsule the tone text needs a stronger light-mode colour, or the tone is carried by a dot or an icon (3:1) and the text stays in `fg` or `fgMuted`.

### The question and the candidates

One question: how does a notice read without a capsule? Four ways, on the same device list (Connected, Paired, Connecting, Blocked: success, neutral, warning, danger):

- **A: text in the tone colour.** "Connected" in green, "Blocked" in red, 10 or 11px.
- **B: a dot and a text.** A 6px dot in the tone, the label in `fgMuted` (the Carbon and DEHN pattern): the colour is on the dot (3:1 is enough), the words are readable in a neutral colour.
- **C: an icon and a text.** A 12px icon (check, refresh, close) in the tone and the label in `fgMuted`: the icon is a shape as well as a colour.
- **D: quiet text.** Only `fgMuted` text; a tone only for a problem (warning, danger); success is not coloured.

### Not verified in round 1

- Primer, Atlassian, Apple and GNOME; the other sample themes and the light palettes (the light numbers above use the sample Ocean light colours); whether a notice also needs a tooltip.

## Sources

- Red Hat, [Badge accessibility](https://ux.redhat.com/elements/badge/accessibility/); Dynatrace, [Status and health](https://developer.dynatrace.com/design/status-and-health); DEHN, [Indicator](https://designsystem.dehn.de/atoms/indicator/); Carbon, [Status indicator pattern](https://www.carbondesignsystem.com/patterns/status-indicator-pattern); Vercel, [Badge](https://vercel.com/design/badge); Wayne State, [Badge](https://wayneui.apps.wayne.edu/docs/components/badge); eBay, [Badge accessibility](https://opensource.ebay.com/evo-web/components/badge/accessibility)

## Round 2 (2026-12-22): decision, B

The user chose **B**: a 6px dot in the tone and the word in the muted colour (the Carbon and DEHN pattern). The prototype and its specimen were deleted. Written: the entry `notice` (tier atoms, adopted), the real component `objects/uidb/qml/ui/UiNotice.qml` and the specimen `NoticeList`. Cost: the pill's state uses (about 4, plus the words of the toggles that the switch replaces) change; the tier and status chips of this window are a separate question (a tag or a notice), not decided.

## Round 3 (2026-12-22): a correction from the measuring tool

`lomo uidb contrast` (new today) measures the pairs on the real `NotchTheme` of every sample theme instead of on colours recalled by hand. It showed that the figure given for the muted word in the light palettes in round 1 and in the entry (6.3:1) was wrong: the real `fgMuted` on a white card is **4.0:1** (4.0 to 4.1 in the three samples), under the 4.5:1 that small text wants. The dark figures (7.5:1) and the tone figures (success 4.58, warning 3.66, danger 6.54 in light) were right. The entry now says it. Open, for the muted colour as a whole and not for the notice: the muted text of the light palette is below 4.5 everywhere it is used at 10 or 11 px.
