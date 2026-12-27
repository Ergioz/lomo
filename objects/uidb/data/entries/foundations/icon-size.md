---
id = "icon-size"
name = "Icon size"
tier = "foundations"
status = "adopted"
tokens = ["icon.small", "icon.large", "icon.micro"]
specimen = "IconSizes"
grounds = ["softCard"]
---
# Icon size: two sizes, 16 for the 22, 26 and 30 controls and 20 for the 38 bar, plus a micro size of 10 inside a knob or a cap (adopted 2026-12-22, research icon-size.md rounds 1 and 2, option C).

Where `icon-style` draws the glyph, this places it in its box. Every icon in a control is one of two sizes: the small icon, 16, in the 22, 26 and 30 high controls (a tab, an icon button, the well of a list row, a pill with an icon), and the large icon, 20, in the 38 high bars (the icon bar). The 10px glyph inside the switch knob and a key cap is outside the list: it is a mark inside a shape, not an icon of a control.

## Follows
- Size scale: the heights 22, 26, 30 and 38 are the containers; the icon is smaller than its box with 3 (in a 22), 5 (26), 7 (30) around the small icon and 9 around the large one in the bar.
- Icon style: the optical size is `clamp(size, 20, 48)` and the weight 300, for these sizes too.

## Imposes
- Only 16 and 20 for the icon of a control. No 11, 12, 13, 14 or 15, and no 18. One chosen exception: the 12px cross of the tab's close button (entry `tab`), kept by the user.
- The icon sits centred in its box and is never larger than the box minus 2 x 3.
- A larger icon than 20 is not an icon of a control (media covers and hero icons are another thing, not covered).
- At scale 1.25 an icon of 16 is 20 device pixels and 20 is 25: both are whole.

One exception (2026-12-27, option B of the captures, over 20 and 48): the weather glyph of the Today hero is 36, an illustration beside the 34px temperature, not the icon of a control.

## Drift
- The notch draws 16 and 20 (the switch, checkbox and tab-close marks are smaller by their own entries).
- Obsidian and Thunar are not checked.
- Not looked at: 16 and 20 on the laptop at scale 1.25.

## Snippet
```qml
UiIcon { theme: theme; name: "search"; size: 16; color: theme.fgMuted }   // a 22, 26 or 30 control
UiIcon { theme: theme; name: "play_arrow"; size: 20; color: theme.fgMuted } // the 38 icon bar
```
