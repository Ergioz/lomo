# Research: the tab (a strip of tabs in a window header or a notch panel): what the code does, what the systems say, and the list of questions to prototype one by one (living document, one section per round).

Feeds the future `tab` entry (tier controls). Nothing is a rule until the user adopts it. The size scale (22, 26, 30, 38) and the spacing list are decided: a tab takes its height from them.

## Round 1 (2026-12-22): census, systems, the list of doubts

### What our code has (three places, three looks)

| Where | Height | Shape | Active | Gap and padding |
| --- | --- | --- | --- | --- |
| Obsidian (`obsidian_notch.css`) | 30 in a header row of 46 (padding 8), radius 10 | pill that hugs its content, text and icon, close button | `block-accent` fill, accent text, weight 600; sidebar tabs 30 x 30 icon-only with a 10 x 2 accent dash at 3 from the bottom | gap 4, side padding 10, icon to title 6 |
| Thunar (`thunar.css`, GTK notebook) | 30 (`min-height`), radius 10 | pill that hugs its content, close button 22 | `block-accent` fill, accent text, weight 600 | margin 6 between tabs, padding 2 10, resting fill `block` |
| Notch header (`NotchPanelHeader`) | 30 x 30, radius 10 | icon-only square | `softAccent`, accent glyph lifted 1, 10 x 2 gradient dash at 3 from the bottom | spacing 8 |
| Segmented control (Clock tabs, Theme polarity) | track 30 now (decided), segments 24 | a different atom: modes of one setting | `softAccent` segment | gap 3 |

Preferences in Thunar still uses the stock underlined notebook tabs (backlog: "notebook tabs"). The kit says "tabs (30 high, active = block-accent + accent label, sidebar tabs get the 10 x 2 dash)" and the radius 10 (the old scale; under the radius rule a control in a window is 4).

Reading: height is already 30 everywhere (the scale's medium), so the height question is a confirmation, not a drift. What differs between places is the resting fill (transparent in Obsidian, `block` in Thunar), the gap (4, 6, 8), the dash (sidebar and notch only), and the content (text, icon, or both).

### What the systems say

| System | What was found | Status |
| --- | --- | --- |
| Material (v1 spec) | fixed tabs 48dp with every tab on one screen at a fixed width set by the widest; scrollable tabs when they do not fit; an M3 port uses 46 and 72 with an icon | official page is Material 1; M3 not confirmed |
| Fluent 2 | a tab list has three sizes small, medium (default), large; pixel heights not found | sizes confirmed, pixels not |
| Adobe Spectrum | two densities, regular and compact: same font, tighter spacing | page found, not read in full |
| libadwaita | the tab bar blends into the header bar; `.inline` removes the background; terminal and editors draw an accent underline for the active tab while the toolkit has no settled selected style; 2021 development styles had `min-height` 24 and 26 | old snippets, current stylesheet not read |
| GitLab Pajamas | equal width (each tab takes an equal share) only for 2 or 3 tabs | design system page |
| Nielsen Norman | tabs for parallel content, short labels, unselected tabs stay visible, one row | articles found, not read in full |
| WPP, Red Hat | tabs that do not fit scroll or move to an overflow menu | design systems |
| Innovaccer | dismissible tabs exist; the user must know how to reopen a closed one | design system |

### The doubts, in the order to ask them (one prototype each, one at a time)

1. **Height and the strip**: 26, 30 or 38 in the header strip, and what the strip row becomes (a block of 46 = 30 + 2 x 8 today).
2. **Width**: tabs that hug their content (Obsidian, Thunar) against equal width (half-width wells today in some Thunar states), and the minimum and maximum width with a long title.
3. **Selected state**: a filled pill (block-accent) alone, the pill plus the 10 x 2 dash (sidebar and notch), or an underline (Preferences, libadwaita terminals); and the resting fill (transparent or `block`).
4. **Content**: text only, icon and text, icon only (sidebar), and the close button (always, on hover, on the active tab only).
5. **Overflow and extras**: what happens when tabs do not fit (scroll, shrink, a list button), and the new-tab button.
6. **Relation to the segmented control**: when to use a tab (navigate between views) and when a segmented control (modes of one setting); the entry should say it.

Each is decided before the next prototype is built. Questions 2 to 5 can change if 1 or 3 changes the shape.

### Not verified in round 1

- Fluent 2 pixel heights of the three sizes; the current Material 3 tab spec; the current libadwaita tab bar stylesheet; the Spectrum and NN/g texts in full; the GNOME HIG tabs page.
- Any study that compares underline and filled-pill indicators (none found).

## Sources

- Material, [Tabs (Material 1)](https://m1.material.io/components/tabs.html)
- Fluent, [Tablist usage](https://fluent2.microsoft.design/components/web/react/tablist/usage), [react-native TabList spec](https://cdn.jsdelivr.net/npm/@fluentui-react-native/tablist@0.8.1/SPEC.md)
- Adobe, [Spectrum tabs](https://spectrum.adobe.com/page/tabs)
- libadwaita, [AdwTabBar](https://gnome.pages.gitlab.gnome.org/libadwaita/doc/1.8/class.TabBar.html); GNOME Discourse, [tab bar in light mode](https://discourse.gnome.org/t/tab-bar-in-light-mode-the-active-tab-is-the-only-darkened-one-and-inactive-tabs-match-the-content-area/39942)
- GitLab, [Pajamas tabs](https://design.gitlab.com/components/tabs); Nielsen Norman, [Tabs, used right](https://www.nngroup.com/articles/tabs-used-right/)
- [WPP tabs](https://developers.os.wpp.com/docs/design-system/components/navigation/tabs), [Red Hat tabs](https://ux.redhat.com/elements/tabs/guidelines/), [Innovaccer tabs](https://design.innovaccer.com/components/tabs/usage/)

## Round 2 (2026-12-22): decision on doubt 1, the tab is 26 high

The user chose **A**: a tab is **26** (small on the size scale) and the header strip is **42** (26 + 2 x 8). The prototype and its specimen were deleted. Consequences, not discussed yet: Obsidian's header row (46, items 30), Thunar's tabs (30) and the notch's header tab buttons (30 x 30) are all 30 today; the kit's "header rows are 46" becomes 42 for a strip of tabs. The other items that share a strip with the tabs (new-tab button, sidebar toggles, back and minimize buttons, 30 today) must follow to 26 or the row looks uneven: this is a part of the header question that is still open (queue: "panel header"). A tab of 26 is the clickable minimum we set, so it is at the limit, not under it. The tab's radius under the radius rule is the block radius 16 minus the inset 8: 8.

## Round 3 (2026-12-22): research for doubt 2, the width of a tab

Asked now, after the height was decided. Findings (searches done today):

- **Equal width** (Material fixed tabs, GitLab Pajamas): each tab takes an equal share, from the container divided by the tab count or from the widest label; only for few tabs (Material: no more than four; Pajamas: two or three) and short labels, so that nothing is truncated.
- **Content width** (Material scrollable tabs): the width of each tab is computed on its own; for longer labels and many tabs; it needs a way to scroll or overflow (doubt 5).
- **A cap with an ellipsis and a tooltip**: component libraries (Mineral UI, LabWindows/CVI, DevExpress with a 200px default) cap the width, cut the label with an ellipsis and keep the full title in a tooltip; Wikimedia Codex says to pair every truncation with a tooltip. A Firefox bug report argues for a small minimum (about 60px) that still shows an icon and a few letters.
- **Not found**: VS Code's own sizing settings (`workbench.editor.tabSizing`), the current Material 3 numbers (the 90 and 360 widths I had in mind are not confirmed), and any study that compares the three.

Our own code: Obsidian and Thunar tabs hug their content (side padding 10), with no cap in Obsidian; Thunar's can reach the window width. The tab count is two or three in the notch, one to many in Obsidian and Thunar. A user opens as many tabs as they want, so an equal-width strip needs the overflow answer too.

Three candidates, from named principles: **hug** (each tab its content plus 12 each side: the width of the label tells what it is), **equal** (the strip fills, tabs share it, a long label is cut: Material fixed, Pajamas), **hug with a cap** (content width between 60 and 140, a longer label is cut with an ellipsis and keeps a tooltip: the component libraries). The horizontal padding is fixed to 12 in the prototype (26 = 14 + 2 x 6 vertical, so the squish is twice the vertical); that padding is the open "squish" question of the backlog and is not decided here. How the strip behaves when even the capped tabs do not fit is doubt 5.

### Not verified in round 3

- Material 3 tab widths; VS Code's behaviour; whether 60 and 140 are good numbers (they come from a bug report and from our label lengths, not from a source).
- The tooltip for a cut label (not prototyped, a note for the entry).

### Sources for round 3

- Material, [Tabs (Material 1)](https://m1.material.io/components/tabs.html), [design tabs (Material 2)](https://m2.material.io/go/design-tabs)
- GitLab, [Pajamas tabs](https://design.gitlab.com/components/tabs); Mineral UI, [max tab width](https://mineral-ui.netlify.app/components/tabs/max-tab-width)
- Wikimedia, [Codex content overflow](https://doc.wikimedia.org/codex/latest/style-guide/content-overflow.html); Mozilla, [bug 344048](https://bugzilla.mozilla.org/show_bug.cgi?id=344048); DevExpress, [MaxTabWidth](https://docs.devexpress.com/WindowsForms/DevExpress.XtraBars.TabFormControlBase.MaxTabWidth)

## Round 4 (2026-12-22): decision on doubt 2, the tab hugs its content

The user chose **A**: a tab is as wide as its text plus 12 on each side (text + 24), no equal width and no cap. The prototype and its specimen were deleted. Consequence to keep in view: with long titles the strip runs out of room (the prototype cut the last tabs at the edge), so doubt 5 (overflow) is now necessary, not optional: some behaviour is needed when the tabs do not fit (scroll, a list button, or a title cap decided there). The padding of 12 was fixed in the prototype, not chosen: it stays in the backlog as the squish padding.

## Round 5 (2026-12-22): research for doubt 3, the selected state

Findings of today's searches:

- **Colour alone is not enough** (WCAG 1.4.1, Chrome's tabs guide): the selected tab needs a shape or a weight cue besides colour. Primer notes its underline does not pass contrast alone, and the bold label (higher contrast than the others) carries the state for low-vision users; NN/g examples also pair bold text with an underline.
- **A fill alone can fail non-text contrast** (WCAG 1.4.11, 3:1): a Firefox bug measured 1.14:1 in light and 1.70:1 in dark between active and inactive tab backgrounds. A soft tinted pill like our `softAccent` is in this class; our pill is paired with an accent label in weight 600, which is the second cue. Not measured for our palettes yet.
- **Forced colours** remove backgrounds and shadows: Chrome advises drawing the indicator with a border (an underline), and a WordPress ticket found a coloured bottom border invisible in high contrast mode too: both need a test.
- **Systems**: Fluent's non-elevated appearances use a flat underline indicator and an elevated one uses rounded tabs with padding (a pill); Adobe Spectrum puts a line under or beside the selected tab; libadwaita has no settled style (terminals draw an accent underline).
- **Not found**: a single rule for pill against underline; Material 3's indicator height (the 3dp I had in mind is not confirmed); Fluent 2's thickness.

Our code: the pill with accent label (Obsidian and Thunar main strips), the pill with the 10 x 2 dash 3 above the bottom (Obsidian sidebars, the notch header), and an underline only in stock GTK notebooks (Thunar Preferences). Three candidates, from the above: **pill and accent bold label** (shape = the fill, weight = second cue), **pill, bold label and the dash** (a third cue; the dash is already ours), **underline and bold label, no fill** (a border-like shape, robust in forced colours). The resting fill (transparent or `block`) is a separate doubt, 3b: fixed to transparent here.

### Not verified in round 5

- Contrast of `softAccent` against the strip in our palettes (it can be measured and put in the entry); forced-colours behaviour of GTK and Obsidian; Material 3 and Fluent 2 indicator sizes.

### Sources for round 5

- Chrome, [Tabbed interfaces](https://developer.chrome.com/docs/modern-web-guidance/guides/ui-components/tabs); Primer, [Underline panels accessibility](https://primer.style/product/components/underline-panels/accessibility)
- Mozilla, [bug 1704347](https://bugzilla.mozilla.org/show_bug.cgi?id=1704347); WordPress, [ticket 65419](https://core.trac.wordpress.org/ticket/65419)
- Adobe, [Spectrum tabs](https://spectrum.adobe.com/page/tabs); CoreAI design system, [TabList](https://microsoft.github.io/coreai-design-system/components/TabList/); Nielsen Norman, [Tabs](https://www.nngroup.com/alertbox/tabs.html)

## Round 6 (2026-12-22): the selected tab is an underline (C); a doubt about hover

The user said they like **C** (no fill, a 2px accent line under the label, accent bold label) for the selected state, and that it raises a doubt: with an underline for the selected tab, should the hovered tab not get the same line in a lighter colour, instead of the pill fill that the prototype showed for hover? Taken as: C is the chosen look of the **selected** tab, and the **hover** is a new question (doubt 3a). If the hover answer asks for a different shape, the selected look is reopened. The prototype of the selected state was deleted.

### Research for the hover question (searches today)

- **Carbon** line tabs: hover changes the label colour, not the line; a hover background exists only for the dismissible variant.
- **Red Hat**: hover and focus share one style; the hovered tab line is a specific grey (about #707070 light, #C7C7C7 dark), a neutral line, not an accent one; the active tab inherits only the focus state.
- **Queensland Health** underlines: hover makes the line thicker (0.5px at rest, 2px on hover) and has its own hover colour token.
- **Chrome and the ARIA practices**: keep the focus visibly different from hover (a hover cue must not look like the focus ring or the selection); do not change the size of a tab between states (a weight change on the selected tab changes its width: ours is semibold on the selected tab, to check); hover and selected styles can be tested in forced-colours mode, where a Mozilla bug reports them invisible.
- **Not found**: a system that draws the same-colour line lighter on hover (the user's idea); the closest is Red Hat's grey line and Queensland's thicker line. No source on a hover fill for underline tabs, other than Carbon's dismissible ones.

### Candidates (hover only; the selected look is fixed to C)

**A: a soft fill** (what the previous prototype showed, the hover of our pill tabs). **B: the same 2px line in a lighter tone** (the user's idea: the accent at 40% intensity, so it is the selected line, softer). **C: a neutral line**, 2px in `fgMuted` (Red Hat's grey line). **D: the label only** goes to `fg`, no shape (Carbon line tabs). The three tabs shown are selected, hovered and resting; the keyboard focus ring is a separate question, to keep different from all of these.

### Not verified in round 6

- Contrast of a 40% accent line on the strip; forced-colours behaviour; whether a weight change shifts the tab width (it can be measured).

## Round 7 (2026-12-22): hover, round 6 rejected, a line that differs in length

The user rejected B (the line lighter), C (a grey line) and D (label only: it does not show what is being selected), and A (the fill) "does not convince". Asked why, they said: **two languages at once**: the selected tab is a line and the hover is a patch. So the hover must be a line too, but B and C were too alike to the selected one (same length and thickness, only the colour differed). Taken as: the hover is an accent line that differs in length or thickness, not in colour. The fill is dropped.

Research (one search today): hover indicators that grow from the centre (a 2px line with a scale transition, as in common hover-underline snippets), and a Webflow thread with a partial-width line on hover and a full-width one on the current item: the same split. No source was found on 1px line weights or on how a short against a full-width indicator affects usability (Material and Carbon guidelines are the next place to look, not done). The 10 x 2 dash is already our own element (Obsidian sidebars, notch header).

Candidates: **the dash** (10 x 2, centred), **half the label** (2px, centred, a grow animation half way), **a thin line** (1px, the label width). A line that grows from the centre on hover and fills on selection (B) also gives the selection a movement; the animation is not drawn in the prototype. Not verified: motion, contrast, forced colours.

## Round 8 (2026-12-22): decision on doubt 3a, the hover is a thin line

The user chose **C**: the hovered tab shows a **1px accent line** the width of its label; the selected tab keeps its 2px accent line and bold accent label. The fill, the lighter or grey line, the label-only, the dash and the half line were dropped; the prototype and its specimen were deleted. Together with round 6 the look is: a selected tab is a 2px line, a hovered tab a 1px line (the same family, thinner), no fill. Not verified: contrast of a 1px accent line, forced colours, and that 1px is crisp at the fractional scales the laptop uses (1.25): to measure.

## Round 9 (2026-12-22): research for doubt 3b, the resting fill, with the user's request for pills around the tabs

The user asked to see the thin-line tab **with pills around the tabs** (each tab with a resting fill), the question that was fixed to "no fill" until now.

Research (one search today): **Carbon** has two kinds: the default **line tab has a transparent resting background** and only a border (our current look); the **container tab** is the emphasised variant, always paired with an attached background container, for larger content areas. Mesa follows the line pattern (transparent, subtle border, secondary label). Utah and Iterable warn that a container background must not clash and the active tab must stay distinct from the inactive ones. A university system draws a light grey tab row with the active tab in a brand fill. No system was found that combines a resting pill with an underline indicator (the user's request); it would be our own mix. Our code: Thunar draws each tab as a pill with the `block` fill at rest, Obsidian draws none.

Candidates, all with the selected 2px line, the hover 1px line and tabs 26 hugging their text: **A: no fill** (the current choice, Carbon line tabs); **B: a deep pill around each tab** (`softDeep`, radius 8, gap 4: like a text field); **C: a lighter pill around each tab** (`softHover`, the card tone). Hover and selection add only the line, not a fill. A shared track holding all the tabs was left out: with the 3px well padding the tabs would be 24 in a 30 track, which is the segmented control (decided as a separate atom).

### Not verified in round 9

- Whether a pill with a line under the label looks like a button with a stroke; contrast of the label on `softDeep`; a system that mixes the two.

### Sources for round 9

- Carbon, [Tabs style](https://www.carbondesignsystem.com/components/tabs/style), [Tabs usage](https://v10.carbondesignsystem.com/components/tabs/usage/); Mesa, [Tabs style](https://mesadesignsystem.lanl.gov/components/tabs/style); Utah, [horizontal tabs](https://gloss.utah.edu/library/components/tab/horizontal-tabs-container-tab-item); Iterable, [Aurora tab](https://aurora.iterable.com/latest/components/tab/design-BuIoXrpT)

## Round 10 (2026-12-22): decision on doubt 3b, a light pill around each tab at rest

The user chose **C**: each tab sits in a `softHover` pill (the card tone, radius 8) at rest; the selected tab adds the 2px line, the hovered tab the 1px line, never a fill. The prototype was deleted. With this the look of a tab is decided (round 2 height 26, round 4 width, rounds 6 to 8 the line states, this round the rest). A **draft entry** was written: `data/entries/controls/tab.md` with the specimen `TabStrip`, status `draft` until the remaining doubts (4 to 6) are decided; the entry says what is open.

## Round 11 (2026-12-22): research for doubt 4, the close button

Content kinds are not a choice: a main strip holds text tabs, the sidebars and the notch header hold icon-only tabs (30 x 30 today); the entry will say so. What is a choice is the **close button** of a closable tab (Obsidian, Thunar).

Research (one search today, mostly browser bug trackers and user feedback, no formal guideline):

- **The common pattern**: the close button always visible on the active tab, on the others only on hover. Mozilla's discussion says the always-visible button on the active tab also works as a second indicator of which tab is open, and that showing it only on hover would make it unreachable by keyboard or touch.
- **Hover-only risk**: it is easy to hit the close button by mistake on narrow tabs (a Firefox bug; hiding it on narrow tabs was by design); the opposite complaint also exists (buttons that vanish when tabs shrink). Some users ask for an always-visible X because tabs are too easy to close.
- **A refinement** (a Figma forum request): an inactive tab shows no close button, so a click only switches to it; the button appears once it is active.
- **libhandy** experimented with a close button on hover.
- **Not found**: a source on layout shift or a reserved slot for the button (so that hover does not move the title). With tabs that hug their text this matters: a button that appears widens the tab.

Our code: Obsidian shows the close button on every tab (icon small 12), Thunar draws a 22 button in every tab. A close button inside a 26 tab is 18 (inset 4), with a 12 icon.

Candidates: **A: always visible** on every tab (the width is text + 12 + 4 + 18 + 4). **B: on the selected and the hovered tab**, with the slot reserved on every tab so nothing moves (same width as A, the button simply hidden on the others). **C: no button in the tab**: closing is by middle click, `Ctrl+W` and the context menu, the tab stays text + 24 (the notch header tabs have none). The icon-only tab and the new-tab button are not in this question.

### Not verified in round 11

- A formal guideline on the close button (none found); whether a reserved empty slot looks like uneven padding; whether middle click exists in every app we skin (GTK notebooks and Obsidian: yes, to confirm).

### Sources for round 11

- Mozilla, [bug 1391808](https://bugzilla.mozilla.org/show_bug.cgi?id=1391808), [bug 1713833](https://bugzilla.mozilla.org/show_bug.cgi?id=1713833); Figma forum, [close button only on hover over the active tab](https://forum.figma.com/share-your-feedback-26/figma-desktop-show-the-close-button-only-when-hovering-over-the-active-tab-60527); MongoDB Compass feedback, [X should always be visible](https://feedback.mongodb.com/forums/924283-compass/suggestions/48856046-tabs-are-too-easy-to-close-x-should-always-be-vis); libhandy, [close-button-on-hover](https://mail.gnome.org/archives/commits-list/2020-September/msg05686.html)

## Round 12 (2026-12-22): decision on doubt 4, two kinds of tab by closability, and a new doubt: title or icon

The user pointed out that some tabs cannot be closed at all (the menu tabs of the notch), so there are two kinds: **fixed tabs** and **closable tabs**. Decided: a closable tab has the close button **always visible** (candidate A: an 18 x 18 button with a 12px cross, width = text + 38); a fixed tab has **no button** (candidate C: width = text + 24). The prototype was deleted. The user also asked for a distinction between **tabs with a title and tabs with an icon**: a new question (doubt 4b), with its own research and prototype below. The draft entry now lists the two kinds.

## Round 13 (2026-12-22): research for doubt 4b, the icon tab

Today's search (one, partial):

- **Carbon**: an icon-only tab has a single label that is both its accessible name and its tooltip; every icon-only control needs a tooltip unless the icon is universally understood; the tooltip appears on focus too.
- **axe** (accessibility checker): an icon-only tab commonly fails "ARIA tab elements must have an accessible name"; the fix is an `aria-label` (a title as fallback).
- **Temenos**: icons communicate less well than text, so standard icons are preferred when alone. **PatternFly**: tabs need unique text; icons inside tabs that have a title are hidden from assistive technology.
- **Not found**: Material's icon-tab dimensions, Fluent's icon-only rules, any study on icon labels (NN/g).

Our code: the notch header tabs and the Obsidian sidebar tabs are icon-only, 30 x 30, glyph 15 (`icon.tab`), the 10 x 2 dash for the active one, the name of the tab nowhere. A 26 high tab changes that: the icon is 14 (`icon.medium`) or 15 (`icon.tab`, an odd size), and the tab can follow the text rule (content + 24) or be a square.

Candidates (all fixed tabs, no close button, the light pill at rest, selected 2px line, hover 1px line): **A**: width = icon + 24 = 38, the line as wide as the icon (14): the same rule as text tabs. **B**: a 26 x 26 square (inset 6), the line as wide as the icon. **C**: a 26 x 26 square, the line is the 10 x 2 dash our sidebars use (the line no longer follows the content width). Whatever is chosen, an icon tab needs a tooltip with its name on hover and on keyboard focus, and an accessible name: it goes in the entry as a rule. The 14 or 15 glyph is not decided here (the prototype draws 14).

### Not verified in round 13

- Material and Fluent icon-tab sizes; any study on icon recognition; how the tooltip looks on a tab (the tooltip atom exists: 22 high, radius 8).

### Sources for round 13

- Carbon, [Tooltip accessibility](https://carbondesignsystem.com/components/tooltip/accessibility/), [IconTab](https://unpkg.com/carbon-components-angular@5.72.0/docs/documentation/components/IconTab.html); Rocket Validator, [aria-tab-name](https://rocketvalidator.com/accessibility-validation/axe/4.12/aria-tab-name.md); Temenos, [tab bar](https://developer.temenos.com/uux/docs/components/tab-bar/usage); PatternFly, [tabs accessibility](https://patternfly.org/2023.02/components/tabs/accessibility)

## Round 14 (2026-12-22): decision on doubt 4b, the icon tab is a 26 x 26 square

The user chose **B**: an icon tab is a **26 x 26 square** (inset 6 around a 14 icon), with the light pill at rest, a 2px selected line and a 1px hover line **as wide as the icon** (14). The prototype was deleted. Rule added to the entry from the research: an icon tab always has an accessible name and a tooltip with that name on hover and on keyboard focus. Still open: whether the glyph is 14 or 15 (the code has 15) and the 30 x 30 icon tabs of the sidebars and the notch header, which become 26.

## Round 15 (2026-12-22): research for doubt 5, overflow and the new-tab button

Since the tabs hug their text and closable tabs pile up (Obsidian, Thunar), the strip will run out of room. Today's search (partial):

- **Two basic options** (Chrome's tabs guide): scroll the tab list, or move the tabs that do not fit into a popup menu; optionally shrink the inactive tabs first so more fit before either applies. Scroll-snap with *proximity*, not mandatory, so a user can stop between tabs.
- **Scroll arrows** (Telerik Blazor, WinUI): buttons at both ends appear when the tabs exceed the room; Adobe Spectrum notes its overflow buttons are visual only and not keyboard-focusable.
- **A menu button** that lists the tabs that do not fit (Telerik, SAP, ServiceNow: leave enough room next to the trigger).
- **Hybrid** (Mozilla's tab overflow design page): a scrolling strip plus a chevron menu; choosing a tab from the menu scrolls the strip to it, which fixes "the selected tab is not visible in the strip"; the downside is getting the scroll speed right.
- **Not found**: fade-edge styling and a minimum tab width (Chrome points to a separate scrollability-hints page, not opened).

Our code: Obsidian has a tab-list button and a new-tab button in the strip; Thunar's GTK notebook scrolls with arrows. The new-tab button belongs to closable strips only and sits outside the scrolling part at the right, 26 x 26, in all candidates.

Candidates (seven closable tabs, one selected; the strip is 460 wide, with the new-tab button fixed): **A: scroll, with a fade at the right edge** as the only hint that there is more (no arrows). **B: scroll plus a list button** (a chevron, 26 x 26) before the new-tab button that opens the list of all the tabs (the menu is not drawn); choosing one scrolls it into view (Mozilla's hybrid). **C: shrink first**: the unselected tabs squeeze to at most 84 wide with an ellipsis, the selected one keeps its full title, and past that the strip scrolls.

### Not verified in round 15

- The fade-edge and minimum-width values (84 is a number of ours, from the label lengths); how scrolling feels (a static prototype cannot show it); the keyboard way to reach a tab that is out of view.

### Sources for round 15

- Chrome, [Tabbed interfaces](https://developer.chrome.com/docs/modern-web-guidance/guides/ui-components/tabs); Mozilla, [Tab Overflow](https://wiki.mozilla.org/Tabbed_Browsing/User_Interface_Design/Tab_Overflow); Telerik, [scrollable tabs](https://www.telerik.com/blazor-ui/documentation/components/tabstrip/scrollable-tabs); Adobe, [tabs overflow](https://opensource.adobe.com/spectrum-web-components/components/tabs-overflow); SAP, [tab bar](https://www.sap.com/design-system/fiori-design-web/v1-139/ui-elements/tab-bar-web-component/usage); ServiceNow, [tab set](https://horizon.servicenow.com/workspace/components/now-uxf-tab-set)

## Round 16 (2026-12-22): decision on doubt 5, the strip scrolls with a fade

The user chose **A**: when the tabs do not fit, the strip **scrolls**, with a soft **fade** at the edge as the only hint that there are more tabs (no arrows, no list button, no shrinking); the **new-tab button** stays fixed at the right, outside the scrolling part. The prototype was deleted. Consequences to settle at migration, not drawn yet: how the strip scrolls (wheel, touchpad, and a keyboard way to reach a tab out of view, which the research flagged: arrows move focus and the strip follows), the selected tab is scrolled into view when it changes, the fade shows on the left too once scrolled, and the fade colour is the strip's (`softCard`). A fade alone gives no list of the hidden tabs: if that proves too little in daily use, the list button (B) comes back as a new question.

## Round 17 (2026-12-22): research for doubt 7, the keyboard focus ring of a tab

Raised by the research of rounds 5 and 6 (the focus must differ from hover and selection) and not asked yet. Today's search:

- **WCAG**: 2.4.7 asks for a visible focus indicator and 1.4.11 (AA) for 3:1 against adjacent colours; the **2px thickness and the focused-against-unfocused contrast are 2.4.13, a AAA criterion**, not required at AA. Its test is a 3:1 change between focused and unfocused pixels, around the component or over an area as large as a 2px perimeter.
- **Focus against selected**: a ring in the same colour as the selected or hover state gives no change (a source example: a brand-coloured ring on a brand-coloured hovered button, contrast 1:1). For tabs the focused tab must be distinguishable from the selected one, not only from the background (an inference from the criterion's wording; no tab-specific source).
- **Two-colour rings** (two colours with 9:1 between them) stay visible on any background.
- **Offset**: a ring with an offset (2px) leaves a gap, but a large offset can be clipped by a container that clips its content. Ours does: the scrolling part of the strip is exactly 26 high and clips, so a ring drawn outside the tab would be cut.

Our kit: the focus is a 1.5px accent outline (`focused` on NotchTile, NotchListRow, NotchButton, the segments of the controls), drawn inside or just outside the shape.

Candidates, shown on a selected tab and on an unselected one: **A: the kit ring**, 1.5px accent, inside the pill. **B: a ring in the foreground colour**, 1.5px `fg` inside the pill (it differs from the accent line of the selected tab). **C: the kit ring with a 2px gap outside the pill**, which needs the scrolling part to be taller than the tab (padding of 4 above and below, so the strip grows) or the ring would be clipped.

### Not verified in round 17

- Contrast of a 1.5px accent or `fg` ring on our palettes; a tab-specific focus guideline (none found); whether 1.5px is crisp at 1.25 scaling; the keyboard model (arrows move focus, Enter or automatic activation), a separate rule.

### Sources for round 17

- W3C, [Understanding 2.4.13 Focus Appearance](https://www.w3.org/WAI/WCAG22/Understanding/focus-appearance); Sara Soueidan, [Accessible focus indicators](https://sarasoueidan.com/blog/focus-indicators/); Level Access, [Focus indicators](https://www.levelaccess.com/blog/focus-indicators-wcag-requirements-and-best-practices/)

## Round 18 (2026-12-22): the focus ring should be lighter than the selected line

The user's reading of round 17: the keyboard ring needs a **border lighter than the line under the tab**, so that the tab is visible, the outline is not exaggerated and does not tire the eyes. No candidate was named: the direction is a thinner or softer ring, inside the pill. Candidates C (gap) is dropped with it; the kit ring (1.5px accent) stays in the next prototype as the baseline.

A real measurement, for the tension with WCAG 1.4.11 (a focus indicator needs 3:1 against the adjacent colours; computed on the Ocean dark palette from `NotchTheme`'s formulas, WCAG relative luminance): the **pill against the strip is only 1.12:1** (softHover on softCard: the pill is a tone, not a contrast), so a ring is the only thing that makes a focused tab stand out. A ring colour blended over the pill: accent 100% 8.8:1, 70% 5.0:1, **50% 3.2:1**, 35% 2.3:1; foreground colour 100% 14.4:1, 70% 7.7:1, **50% 4.6:1**, 35% 3.0:1 (against the strip they are a little higher). So a lighter ring passes 3:1 down to about accent 50% or foreground 40%, and fails below. Not measured: the light palettes (they differ: softHover is nearly white there), the other sample themes, the blend of an anti-aliased 1px line.

Candidates, ring inside the pill (clip-safe): **baseline: the kit ring**, 1.5px accent (8.8:1). **A: thin**, 1px accent (8.8:1). **B: thin and soft**, 1px accent at 50% (3.2:1, the lightest that passes). **C: thin, foreground colour at 50%**, 1px (4.6:1), a neutral that cannot be taken for the accent line.

## Round 19 (2026-12-22): the ring is B (1px, accent at half strength); its render is a new question

The user chose **B** of round 18: a **1px accent ring at 50%**, inside the pill (3.2:1). They are not convinced by how a line so thin renders, and ask whether a fade going inward from the outline, in the outline's own colour, would fix it. Taken as: colour and strength decided, the **rendering** of the ring is open (doubt 7b).

Why it looks poor, from our own set-up: the laptop runs at scale 1.25 (`outputs-laptop.kdl`), so a 1px line is 1.25 device pixels wide and is drawn blurred or uneven; the desktop may be at 1. The research (one search today, all browser trackers and standards discussions) says the same of the web: on fractional ratios a 1px line is blurred in Chrome and crisp but uneven in Firefox; shadows can be one device pixel on some sides and two on others; the practical advice is to set the width from the device pixel ratio and to keep the ring inside the border box with a real border (WordPress moved from a shadow ring to a 1px border for this reason), and a W3C proposal rounds border widths to whole device pixels (minimum one). No source was found on an inward fade for a focus ring; it is our own idea, close to an inner glow.

Candidates (all 50% accent at the edge, inside the pill): **baseline: B as drawn** (1px). **A: a short inward fade**: the ring plus a second line inside it at about 20%, 2px in all. **B: a long inward fade**: four lines at 50, 30, 16 and 8%, 4px in all. **C: snapped to the device**: no fade, the ring is exactly 2 device pixels wide (`2 / devicePixelRatio`, 1.6 logical px at 1.25), so it is crisp at any scale. The fade makes the ring look softer and hides an uneven edge, but it also makes the tab look "lit" inside and can approach the selected pill's tone; the snapped ring stays a line.

### Not verified in round 19

- How the prototype looks at scale 1: it draws on the screen it is opened on; the user's laptop is 1.25. The contrast of the faded lines (only the outer line counts for 3:1); the light palettes.

### Sources for round 19

- Mozilla, [bug 1494949](https://bugzilla.mozilla.org/show_bug.cgi?id=1494949), [bug 1849323](https://bugzilla.mozilla.org/show_bug.cgi?id=1849323); WordPress, [ticket 65645](https://core.trac.wordpress.org/ticket/65645); W3C CSS, [rounding borders to device pixels](https://lists.w3.org/Archives/Public/public-css-archive/2025Oct/0137.html)

## Round 20 (2026-12-22): the inward fade reads as glass; flat solutions

The user liked the short inward fade (A of round 19) but says it gives the idea of **glass**, which they do not like. They are right by our own kit: decision 13 of `docs/notch-ui-kit.md` removed every gradient and every 1px outline from the shell because "the vertical gradient plus translucent hairline was the recipe of a glass surface", and says "a level is told apart by its tone, focus by the 1.5px accent ring". A ring with a fade inside it is exactly that recipe (an outline plus a gradient). The fade candidate is dropped.

Research (one search today): flat focus indicators are a **solid outline, with an offset** (Red Hat: solid, 3px, offset 3px, an inset variant when it would overflow); WCAG favours a solid outline of at least 2 CSS px and its own examples show an **inset indicator can fail the minimum-area test at 2px while an outset one passes**; a gap is made with an outline offset or a shadow in the parent's colour; WCAG's two-colour technique (C40) keeps a ring visible on any background. Nothing found on glass or gradient borders. Our options, all flat (no gradient, no fade):

- **A: the snapped ring** (round 19's C): one solid line, exactly 2 device pixels wide, accent at 50%, inside the pill. It fixes the render and stays a line.
- **B: tone only**: no outline, the pill takes the flat accent-tinted tone (`softAccent`), so the keyboard state is told apart by tone like our levels. The selected tab keeps its line on top.
- **C: the snapped ring outside the pill with a 2px gap** (Red Hat's offset ring): a flat line, never clipped only if the strip grows (4px of room around the tabs).

Not verified in round 20: whether B (tone) is distinct enough from the resting pill (softHover against softAccent); the contrast of a tone against the strip (the 3:1 rule is for a focus indicator and a tone alone is probably below it); how a ring outside looks in the scrolling strip.

### Sources for round 20

- Red Hat, [Focus indicators](https://ux.redhat.com/foundations/interactions/focus-indicators/); W3C, [Understanding 2.4.13 Focus Appearance](https://www.w3.org/WAI/WCAG22/Understanding/focus-appearance), [Technique C40](https://www.w3.org/WAI/WCAG21/Techniques/css/C40); Craft CMS, [custom focus indicators](https://craftcms.com/blog/custom-focus-indicators-with-css-variables); Tailwind, [ring offset](https://TailwindCSS.com/docs/ring-offset-width)

## Round 21 (2026-12-22): one look for mouse hover and keyboard focus (a rule for all atoms)

The user proposed that **hover with the mouse and with the keyboard, like the other behaviours, look the same**, so there are no strange cases when the mouse and the keys are mixed. My answer was yes, with a condition, and the user asked for a prototype that shows it. The question moves from the tab to a **rule for every atom** (it will become a foundation entry, "interaction states"), so the focus-ring prototypes of rounds 17 to 20 were deleted.

Research (searches of rounds 6, 17 and today): the sources support **one shared highlight** for hover and keyboard focus: a Mozilla bug asks that hover and focus styles generally match; Deque says a good focus state can be the hover state if the hover is obvious; Visa's controls look the same on focus as on hover (plus a dotted border); Minnesota IT adds that when hover and focus share a design, at least one indicator must meet non-text contrast (3:1). Against it: Red Hat and Chrome treat them as different states, and Oregon State says focus should be an extremely visible change, since the hover is sometimes barely visible. CSS-Tricks warns that a joined `:hover, :focus` rule shows a ring on mouse clicks, and suggests `:focus-visible` (in our shell there is no such risk: the "current item" is one state set by the pointer when it moves and by the keys). Our kit already says it: "hover and keyboard share one selection, and hover selects only when the pointer moved" (`docs/notch-ui-kit.md`).

The condition, measured on the Ocean dark palette (a notch card of `softCard`): the **tone** of a hovered row, `softHover`, is **1.12:1** against the card, and `softAccent` is 1.37:1; an **accent line** is **9.85:1**. So a tab (whose hover is a line) can share its hover as focus; a row whose hover is only a tone cannot, because a keyboard user would not see where they are. Hence the rule to prototype: "the look is the same, and it must be visible enough to be a focus", which for tone-only atoms means adding a line (the tab's own language: a line under a tab, a line at the left of a row).

The prototype shows two panels per candidate (mouse on the second item, keyboard on the second item) with a tab strip and three rows. Candidates: **today** (hover and focus differ: the line and a ring for the tab, a tone and a 1.5px accent ring for the row); **the same, as it is** (the tab line and the row tone for both: the row's focus is almost invisible); **the same, made visible** (the tab line, and for the row the tone plus a 2px accent line at its left edge, the same line language as the tab).

### Not verified in round 21

- The other sample themes and the light palettes; how the left line looks on a row with a well; which atoms hover with a tone only (the list is in the entry to come).

### Sources for round 21

- Mozilla, [bug 2031398](https://bugzilla.mozilla.org/show_bug.cgi?id=2031398); Deque, [designing usable focus indicators](https://www.deque.com/de/blog/give-site-focus-tips-designing-usable-focus-indicators/); Visa, [states](https://design.visa.com/base-elements/states/usage/); Minnesota IT, [accessibility blog](https://mn.gov/mnit/media/blog/index.jsp?id=38-680276); Oregon State, [focus](https://accessibility.oregonstate.edu/focus); Red Hat, [focus indicators](https://ux.redhat.com/foundations/interactions/focus-indicators/); CSS-Tricks, [hover and focus](https://css-tricks.com/?p=323313)

## Round 22 (2026-12-22): decision, hover and keyboard focus share one look, made visible

The user chose **"the same look, made visible"**: hover with the mouse and focus with the keyboard look the same, and the look is visible enough to be a focus. For the tab: the 1px accent line (already decided for hover) is also the keyboard focus, no ring. For a row: the `softHover` tone plus a 2px accent line, 14 high, at its left edge, in the same "line" language as the tab. The prototype was deleted. A foundation entry was written: `data/entries/foundations/interaction-states.md` (adopted) with the specimen `InteractionStates`. The tab entry points to it. Cost: every atom whose focus is the 1.5px accent ring of the kit (rows, tiles, buttons, icon buttons, the segments) needs its marker decided one by one (queue), and decision 13 of the kit changes. Open: the 1px line's render at scale 1.25 (snap to device pixels?), light palettes and other themes (not measured).

## Round 23 (2026-12-22): research for the sharpness of the 1px line

The 1px accent line is now the hover and the keyboard focus of the tab (and the same language marks a row), so how it renders matters. Our screens: the laptop is at scale **1.25** (`outputs-laptop.kdl`), the desktop monitor at 1.

Research (one search today, Qt bug trackers, KDE and forums):

- **Root cause**: Qt Quick does not snap item geometry to physical pixels, so a 1px line covers sometimes one and sometimes two physical pixels, and antialiasing spreads it further; a KDE report states that a 1.25px stroke cannot be mapped onto whole pixels without blur or clipping (QTBUG reports: uneven 1px lines at 1.25 and 1.5, borders thicker and thinner while a window moves).
- **Fixes in Qt**: a change "stabilise rendering of Rectangle borders under fractional scaling" was merged (6.4 and LTS 6.2), and a `border.pixelAligned` property of `Rectangle` was documented (6.5 to 6.7): both are for borders. Our lines are filled thin rectangles, not borders.
- **Workaround**: compute widths and positions in device pixels (`n / devicePixelRatio`), align the edge to the device grid, and turn antialiasing off for a straight line so it is not smeared. An alternative is to accept some softness.
- **Not verified**: our Qt and Quickshell versions against the merged fixes; whether the layer-shell window is rendered at 1.25 in one step or scaled by the compositor (that can blur everything regardless of what QML does); what happens at other fractional scales.

Candidates, for both lines of the tab (hover or focus, and selected), all in the tab's accent: **A: logical pixels**, as now (hover 1, selected 2: at 1.25 that is 1.25 and 2.5 device pixels, antialiased). **B: whole device pixels, the same weight**: hover 1 device pixel, selected 2, the edge aligned to the device grid, no antialiasing (at 1.25 that is 0.8 and 1.6 logical pixels: slightly thinner; at scale 1 identical to A). **C: whole device pixels, one more**: hover 2 device pixels, selected 3 (1.6 and 2.4 logical at 1.25; at scale 1 it is 2 and 3, bolder than A).

### Sources for round 23

- Qt, [QTBUG-108831](https://bugreports.qt-project.org/browse/QTBUG-108831), [QTBUG-123210](https://bugreports.qt.io/browse/QTBUG-123210), [QTBUG-131705](https://bugreports.qt.io/browse/QTBUG-131705), [QTBUG-123062](https://bugreports.qt-project.org/browse/QTBUG-123062); KDE, [bug 489464](https://bugs.kde.org/show_bug.cgi?id=489464), [bug 447624](https://bugs.kde.org/show_bug.cgi?id=447624), [bug 482336](https://bugs.kde.org/show_bug.cgi?id=482336); Qt forum, [thread](https://forum.qt.io/post/840418)

## Round 24 (2026-12-22): decision, the lines stay in logical pixels (A)

The user chose **A**: the hover and focus line (1px) and the selected line (2px) are drawn in **logical pixels**, as they are now, with antialiasing; no snapping to device pixels. The prototype was deleted. The entry `interaction-states` no longer lists the snapping as open. A reminder from the research: if a blur is noticed on the laptop at scale 1.25 it can be revisited with the device-pixel options of round 23.

## Round 25 (2026-12-22): the window now uses the tab

The user asked that the UI database be made of the pieces it decides: each addition to Components updates the window itself, while the elements not yet chosen stay as they are. Done for the tab: the real component `objects/uidb/qml/ui/UiTabStrip.qml` (fixed text tabs: 26 high, text + 24, light pill, 2px selected line, 1px current-item line for mouse and keys, arrows and Enter) is used by the tab specimen and by the view switch (Components, Prototypes) of the window's top bar, in a block of radius 16 and inset 8. The rule for every next element is in `docs/agents/ui-database.md`, section "The database uses what it decides". The pills of the top bar (Dark, Light, Measures, the sample themes) are not decided yet and stay as they were.

## Round 26 (2026-12-22): research for the last doubts of the tab; first, the icon size

The tab entry is still a draft for three points (icon size, the horizontal padding as a role, tab against segmented control). Asked one at a time, as the rules say, starting with the icon.

Our own numbers (`objects/theme/data/metrics.json`): the icon sizes are **16 large, 15 tab, 14 medium, 13 button, 12 small, 11 tiny**, plus 18 and 20 for the icon bars: six sizes within five pixels, the same crowding the heights had before the size scale (steps one apart cannot be told). The tab uses 15, the odd one between 14 and 16. In a 26 square the icon takes 12 (46%), 14 (54%), 15 (58%) or 16 (62%).

Research (one search today): Material puts a 24dp icon in a 48dp target (50%), with the touch target extending beyond the visible shape; eBay's design system has a 32px button with a 16px icon and a 40px one with a 20px icon (50%); a Figma answer gives 12px of padding for a 24px icon. Nothing found for Fluent or GNOME. So the common ratio is about half the box. A 26 box gives 13: between our 12 and 14; the size scale already derives 26 from 14 (26 = 14 + 2 x 6).

The six sizes are a foundation of their own ("icon size": what each size is for), not decided yet (queue). For the tab only, candidates drawn with real glyphs in a 26 x 26 icon tab: **12** (46%, the "small" size), **14** (54%, "medium", what the size scale uses as content), **15** (58%, today's `icon.tab`), **16** (62%, "large"). The lines stay as wide as the icon.

### Not verified in round 26

- Fluent and GNOME icon-in-button ratios; how the glyph strokes look at each size at scale 1.25 (the glyphs are vector paths, they scale).

### Sources for round 26

- Google, [Touch target size](https://support.google.com/accessibility/android/answer/7101858); eBay, [Icon button](https://playbook.ebay.com/design-system/components/icon-button); Material, [System icons](https://material.io/design/iconography/system-icons.html); Ishadeed, [Target size](https://ishadeed.com/article/target-size/)

## Round 27 (2026-12-22): decision, the icon of a tab is 14; one style for every icon

The user chose **B**: the icon inside a 26 x 26 icon tab is **14**. The prototype was deleted. They added a rule of their own: **all icons must have the same style**, otherwise the interface looks disconnected; as the example, the gear and the monitor of the Thunar sidebar: the gear is filled, the monitor is outlined, and they **prefer the monitor's outlined style**.

This is a foundation, not a tab detail, and it matches an item already in the queue (Thunar audit T2: the sidebar mixes filled glyphs, home, Trash and File System, with outlined ones, Computer, Recent, Code, Documents). Two places draw our icons: `NotchGlyph.qml` (69 vector glyphs drawn as filled shapes of the notch, among them the solid gear) and the `Lomo-Material` icon theme generated by `targets/icons.rs` (Material Symbols Rounded for the UI icons, which is a variable font with a fill axis: to verify). Written to the queue as one item: **icon style**: outlined, one weight, the monitor as the model; audit of both sets for filled glyphs; and the icon-size item stays separate. The entry `tab` gets the icon size now and refers to the style.

## Round 28 (2026-12-22): research for the horizontal padding of a text tab

Asked now, as the next of the last two doubts. The vertical padding is fixed by the size scale (26 = 14 + 2 x 6); the horizontal one has been 12 on each side (text + 24) since the width prototype, where it was fixed, not chosen.

Research (one search today): a UX guide suggests the horizontal padding of a button be **twice** the vertical one (the "inset squish" of Curtis, round 3 of the spacing research); Material 1: 16dp on each side of a button text, with a dense variant 32dp high keeping the 16; Adwaita: 16px on each side for text buttons since a 2014 change, with a narrower 10px for the stack-switcher buttons of a header; Carbon reserves a large asymmetric right padding for an icon. I could not confirm the current Material 3 or Fluent 2 numbers (the Fluent page found was for Android and gave no padding).

On our scale the horizontal paddings available are 8, 12 and 16 (spacing list 3, 4, 6, 8, 12, 16, 24). With a vertical padding of 6 they give a ratio of 1.33, 2 and 2.67. 12 is the twofold squish and is what the tab has now; 8 is tight, 16 is Material's and Adwaita's.

Candidates: **A: 8** (text + 16), **B: 12** (text + 24, today), **C: 16** (text + 32). The close button of a closable tab keeps its own 4 on the right.

### Not verified in round 28

- Current Material 3 and Fluent 2 paddings; whether the padding of a tab should equal that of a button (the button's own padding is not decided).

### Sources for round 28

- GNOME, [Adwaita padding overhaul](https://lists.gnome.org/archives/commits-list/2014-July/msg05384.html), [HIG buttons](https://developer.gnome.org/hig/patterns/controls/buttons.html); Material, [Buttons (Material 1)](https://m1.material.io/components/buttons.html); Carbon, [Button style](https://www.carbondesignsystem.com/components/button/style); Uxcel, [Button width](https://app.uxcel.com/lessons/anatomy-iii-298/button-width-2345)

## Round 29 (2026-12-22): the user's rules: the pill and the line are only for the current item; padding 8

The user gave three things:

1. **A bug in the component**: the hover did not turn off when the pointer left the tab's area, and moving from one tab to another left the line lit. Cause: a click took the keyboard focus for the strip, and a strip with focus ignored the pointer leaving; the current item was also kept after a click. Fixed in `UiTabStrip`: the pointer sets the current item only when it moves, the gaps and the outside give none, a click no longer takes focus, and the current item goes back to the keys (if they were used) or to none when the pointer leaves.
2. **A correction of their own earlier choice**: a tab without hover has **neither the pill nor the line under it**; "those two things are for hover only". The decision of round 10 (a light pill around every tab at rest) is **withdrawn**. New look: at rest a tab is plain text; the **current item** (pointer or keys: one look) has the `softHover` pill and the 1px accent line; the **selected** tab has the accent semibold label and the 2px line (my reading: the selected tab keeps its line and label, since "not colour alone" needs a shape, and has no pill unless it is also the current item; if the user meant otherwise, the entry changes). The same language as the row, whose current item is a tone plus a line. The entries `tab` and `interaction-states` and both specimens were updated.
3. **The padding prototype: A**: 8 on each side, so a text tab is the text plus 16 (and plus 30 with the close button). The prototype was deleted.

Left open for the tab: only the usage rule against the segmented control.

## Round 30 (2026-12-22): the tab is adopted

Last point, the usage rule against the segmented control, written by us and accepted by the user ("si ok va bene"): a tab moves between parallel views of the same thing, a segmented control chooses a mode of one setting. The entry `tab` is now `adopted`. What the code still has to follow (listed in its Drift): 30 high tabs with the old fill in Obsidian and Thunar, the 30 x 30 icon tabs with the 10 x 2 dash in the sidebars and the notch header, the strip of 46, a pill at rest in Thunar, the icon of 15, the stock underlined tabs of Thunar Preferences. The component `objects/uidb/qml/ui/UiTabStrip.qml` is used by the window.

## Round 31 (2026-12-22): the component covers the decided gaps

No new decision. `UiTabStrip` now draws what rounds 12 to 16 and 27 decided: icon tabs (26 x 26, icon 14, lines 14 wide), closable tabs (text + 30, an 18 x 18 close button with a 12px cross, always visible), a scrolling strip (wheel and keys, the selected or key-reached tab is scrolled into view) with a 28 wide fade of the strip colour on each side that hides tabs, and the fixed new-tab button. The specimen shows the three kinds. Left out because nothing is decided: the tooltip of an icon tab (no tooltip entry), the look of the close and new-tab buttons on hover and press, and a drag to reorder. They are in the backlog. The fade is a colour gradient to the strip colour, not a glass effect: it carries no outline.

## Round 32 (2026-12-22): the close button follows the icon button and the icon size

The tab's buttons were queued to follow the icon button entry. The **new-tab button** (26 x 26, an `add` glyph) is an icon button at its size; whether it is filled like the others is a question for the next prototype. The **close button** (18 x 18, a 12px cross, always visible, at the right of a closable tab, 4 from the edge) no longer fits the decisions: the glyph size 12 is not in the icon size entry (16, 20 and a micro 10 inside a shape), and the 18 box is below the 24 target of WCAG 2.2 and is not on the size scale. Research (one search today, Mozilla bug reports only): Firefox's close button was about 20 square, then 24 in Proton, with a transparent resting background and a hover fill; users complained when the hit area shrank and asked for the hover fill to reach the tab's edges; a developer hides the button on background tabs because a large target on a narrow tab invites accidental closes (our tabs always show it and hug their text). Nothing found for Chrome and VS Code.

Candidates (all in a 26 high tab, the box at the right, 4 from the edge, the tab width = text + 8 + box + 4): **A: today** (18 box, 12 glyph, no hover fill; breaks icon-size); **B: 18 box, a micro 10 glyph, a `softHover` tile on the button itself when it is the current item** (the same hover for the pill of the tab and the button, nested); **C: 22 box, the small 16 glyph, the tile on hover** (the icon size entry's size; leaves 2px above and below in a 26 tab); **D: 22 box, a micro 10 glyph, the tile on hover** (a larger target with a small mark). Costs: A has a glyph the foundations forbid and no sign of what is clickable; B keeps the tab's width (text + 30) and the target is 18; C is the most legible and the target is 22, but the tab is 4px wider and the box nearly fills the tab height; D has the larger target and a small mark, and the tab is 4px wider. The tab also holds a pill of its own on hover, so the button's tile is a lighter tone inside a tone, which is not measured.

## Round 33 (2026-12-22): decision on the close button, A with a red cross

The user chose **A** (the 18 box and the 12 cross, no tile) with one change: the **cross turns red when the pointer is on the cross**. They added that, for such small buttons, the most we could use is **a small round pill** behind the cross (not drawn, not chosen). The prototype and its specimen were deleted. `UiTabStrip` colours the cross with `danger` while the pointer is on the close box (the strip tracks `closeHotIndex`); the rest is as it was. What it costs: the 12 is an exception to the icon size entry (written there, like the 10 of the knob); the target is 18, under the 24 of WCAG 2.2, and the red is a colour-only cue (the cross is the button's own shape, and the tab already shows its pill and line); the close button has no pressed look of its own (the tab, the layer and 0.98, takes it); with no tile the hover is only the colour. Open: whether the new-tab button is filled like an icon button or plain like a tab.

## Round 34 (2026-12-22): research for the new-tab button

The new-tab button (26 x 26, an `add` glyph, fixed at the right of a closable strip, outside the scrolling part) is an icon button by size and glyph (16). The question is its rest look in a strip where tabs have **no fill at rest** (text only, a pill and a short line for the current one): the icon button entry makes an icon button filled at rest (`softDeep`), so a filled "+" at the end of a row of plain tabs would be the only filled item. Candidates (a strip of three closable tabs and the button at the right): **A: plain like a tab** (no fill, a muted `add`, the `softHover` pill for the current item, as today); **B: filled like an icon button** (`softDeep` at rest, radius 6; the strip's tabs have radius 8); **C: a round pill** (the user's idea for small buttons: a 26 circle, `softDeep`, no corner radius, the one round shape of the strip). Costs: A is quiet and consistent with the tabs, but the button reads as a tab with a "+" until the pointer is on it; B follows the icon button rule and stands out as the one filled item, in a different radius than the tabs; C is the clearest "this is a button, not a tab" and introduces a round shape that no other atom has (the kit's radii are 4, 6, 8, 12 and the round dots and knobs). Not verified: how other tab strips draw it (Chrome's is a round plus on hover; Firefox's a plain plus); one search was not made for this round.

## Round 35 (2026-12-22): decision on the new-tab button, B

The user chose **B**: the new-tab button is an icon button, 26 x 26, radius 6, a `softDeep` fill at rest, the `softHover` tone and the `fg` glyph under the pointer. The prototype `tab-new` and its specimen were deleted; `UiTabStrip` draws it. What it costs: it is the one filled item of a strip of plain tabs, and its radius (6) differs from the tabs' (8): the icon button entry's rule (6 in a card), taken as written. A and C are gone (the round pill for the button was not chosen; the user wants the round pill for the cross, below).

## Round 36 (2026-12-22): the user withdraws "no pill behind the cross"; research for the round pill

The user asked that the cross of a tab, **on hover, have a round pill around it**. Round 33 had recorded "a small round pill: the most it could take, not drawn"; it is now wanted, so the close button's look is open again (the red cross stays as the starting point).

Research (one search today, standard): found only Firefox material. The close icon's hover background comes from the icon itself; user stylesheets commonly set a red background and a small `border-radius` on the hover of the close icon; a Firefox 63 thread asks for the hover background to sit close to the tab's bottom-right corner to be easier to hit; Chrome shows the close button on background tabs when hovered (cited in a Firefox bug closed as WONTFIX for accidental-click reasons). I found no source for the exact shape in Chrome or Edge today (the round hover of Chrome's tab close is from my memory, not verified).

One point that comes from our own tokens, not the web: when the pointer is on the cross it is also on the tab, so the tab's `softHover` pill is already lit; a circle in `softHover` would vanish into it. The neutral circle must therefore be a layer of `fg` (12 percent), the same device as the pressed layer (10 percent), or a different tone (`softDanger`).

Candidates, one question (the look of the cross on hover; the circle is 18, the existing box, the cross stays 12): **A: no pill, red cross** (today); **B: grey circle, cross in `fg`**; **C: grey circle, red cross**; **D: `softDanger` circle, red cross**. Costs: B has no colour signal, only shape; C is the closest to the user's words and adds a colour cue on top of the shape (so red is no longer the only cue); D is the loudest and puts a red disc on every tab the pointer crosses; all of B, C, D add a circle, the one round shape in the strip (the new-tab button is now a 6 radius, not round).

### Not verified in round 36

- The exact hover of the close button in Chrome, Edge, Safari and Firefox today; whether a 12 percent layer reads against `softHover` in light themes (the prototype shows it, not measured: add a contrast pair if the user picks B, C or D).

### Sources for round 36

- Mozilla, [bug 1432630](https://bugzilla.mozilla.org/show_bug.cgi?id=1432630), [support thread 1243705](https://support.mozilla.org/en-US/questions/1243705); Microsoft, [Edge insider thread on the close button of background tabs](https://techcommunity.microsoft.com/discussions/edgeinsiderdiscussions/hide-close-tab-button-on-background-tabs-until-hover-like-old-edge/834912/replies/1095427)

## Round 37 (2026-12-22): decision on the close button, A again: no pill, red cross

The user chose **A** of the `tab-close` prototype: no pill behind the cross; on hover only the cross turns red, as decided in round 33. The round pill they had asked for was drawn (grey circle with an `fg` cross, grey circle with a red cross, `softDanger` circle) and not chosen. The prototype and its specimen were deleted, and the temporary `closePill` property was removed from `UiTabStrip`. What it costs: the same as round 33 (the target is 18, under the 24 of WCAG 2.2; the red is a colour cue on top of the cross's own shape and the tab's pill and line; no pressed look of its own). The close button is closed; the strip has no open question.
