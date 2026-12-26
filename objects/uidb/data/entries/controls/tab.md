---
id = "tab"
name = "Tab"
tier = "controls"
status = "adopted"
tokens = ["size.small", "space.4", "radius.control"]
component = "UiTabStrip"
specimen = "TabStrip"
grounds = ["softCard"]
---
# Tab: one view of several in a strip, 26 high, hugging its text, plain text at rest; a pill and a 1px line for the current item, a 2px line for the selected one (adopted 2026-12-22, research tab.md rounds 2 to 30).

A tab switches between parallel views (the files of a folder, the notes of a vault, the panels of the notch). It is the same atom in Obsidian, Thunar and the notch header. Use a tab wherever choosing swaps the whole content below it, at any level: the panels of the notch, the files of a folder, and also the views inside a panel (Focus: History and Rules; Calendar: Agenda, Day, Tasks; Weather: Now, Hourly, 7 days), so a panel may have a row of tabs in its header and another under its title. Use the segmented control (entry `segmented-control`) for a setting, a mode, or how or in what range one thing is shown. This is our own rule, chosen on a prototype; Apple draws the line by scope instead.

## Follows
- Size scale: height 26 (small); the strip that holds the tabs is 26 + 2 x 8 = 42.
- Spacing: gap between tabs 4; horizontal padding 8 on each side (chosen on the padding prototype, tab.md round 29).
- Corner radius: the tab is a control in a block of 16 with inset 8, so its radius is 8.

## Imposes
- Close button (chosen 2026-12-22, option A of the close prototype with a change by the user): an 18 x 18 box at the right, 4 from the edge, a 12px cross, always visible; the cross turns red (`danger`) while the pointer is on the cross itself; no tile behind it. The 12 is an exception to the icon size entry, like the knob glyph. A round pill behind the cross was drawn on 2026-12-22 (a grey circle, a red circle) and the user kept this look (round 37).
- Icon tab (decided 2026-12-22): a 26 x 26 square around a 16 icon (the icon size entry; round 27 of the tab research chose 14, replaced on 2026-12-22) (all icons in the style of the entry `icon-style`: outlined, weight 300), the lines as wide as the icon (16); it always has an accessible name and a tooltip with the name on hover and on keyboard focus.
- Overflow (decided 2026-12-22): when the tabs do not fit, the strip scrolls; a fade at the edge (28 wide, the colour of the strip) hints at the hidden tabs; the selected tab is scrolled into view; the new-tab button is fixed at the right outside the scrolling part: an icon button (26 x 26, radius 6, a `softDeep` fill at rest, `softHover` and the `fg` glyph under the pointer; chosen 2026-12-22, option B), the one filled item of the strip. No arrows and no list button.
- Width: the text plus 16 (it hugs its content); no equal width and no cap. Two kinds: a fixed tab (the menu tabs of the notch) has no close button; a closable tab (Obsidian, Thunar files) has an 18 x 18 close button with a 12px cross always visible at its right, 4 from the edge, and is text + 30 wide.
- Rest: plain text in the muted colour. No pill and no line on a tab that is not the current item or the selected one (the user corrected the earlier "pill at rest", round 29).
- Current item (under the pointer, or reached with the keys, the same look): a `softHover` pill (radius 8) and a 1px accent line the width of the label at the bottom edge; the label turns `fg`. The pill and the line exist only for the current item and go off as soon as it moves or the pointer leaves.
- Selected: a 2px accent line the width of the label at the bottom edge, the label in accent and semibold, no pill unless it is also the current item. The selected look never relies on colour alone (bold label and line).
- Keyboard focus is the same look as hover (one shared "current item", entry `interaction-states`): the pill and the 1px accent line, visible enough (9.85:1 for the line) to serve as a focus; no ring.

- Folder look (chosen 2026-12-26, option E of page-head and A of folder-line, research containers.md): the view switch of a page card. 30 high; the selected tab is filled with `theme.sectionFill`, radius 6 on top, and runs into the section below; the 2px accent line stays under the label. Current item: the `softHover` tone, radius 6. `UiTabStrip { folder: true }`.

## Drift
- No page uses the folder look yet: the view switches of Weather, Calendar and Focus are line tabs until the migration.
- Obsidian and Thunar still draw a 30 high tab (radius 10), with the `block-accent` fill for the selected tab; the sidebar and the notch header use a 30 x 30 icon tab with a 10 x 2 dash. Thunar draws a `block` pill on every tab at rest, which is no longer the look (pill only for the current item). Preferences in Thunar uses stock underlined tabs.
- The strip is 46 in Obsidian (30 + 2 x 8) and must become 42; the items that share it (new tab, sidebar toggles, back and minimize buttons) are 30 and must follow to 26.
- The code uses an icon of 15 in the tab (`icon.tab`) and 30 x 30 icon tabs: both change. The view switches of Focus, Calendar and Weather are `UiTabStrip` (migrated 2026-12-26).

- Pressed (entry `interaction-states`): the tab under the held mouse button gets the 10 percent layer and 0.98 (the close button and the new-tab button have no pressed look of their own yet).
- Disabled (entry `interaction-states`): a tab with `disabled: true` is at 0.5 opacity, has no pill and no tooltip, does not react to a click and is skipped by the arrow keys; `enabled: false` does the same for the whole strip.
- The component `UiTabStrip` covers every kind of the entry (text, icon, closable, scrolling with the 28 wide fades, the fixed new-tab button; `Accessible.name` on every tab). Not in it: the tooltip of an icon tab (there is no tooltip entry yet, so only the accessible name is set), the hover and pressed look of the close button and of the new-tab button (not decided: they show only a colour change and the light pill), dragging to reorder, and the keyboard focus of the new-tab button. The scrolling was checked in a still capture, not with a wheel.

## Snippet
```qml
// tab: 26 high, text + 16 wide, radius 8, a pill only for the current item
Rectangle { height: 26; width: label.implicitWidth + 16; radius: 8; color: current ? theme.softHover : "transparent"
    Rectangle { visible: selected; width: label.implicitWidth; height: 2; x: 8; y: parent.height - 2; color: theme.accent } }
```
