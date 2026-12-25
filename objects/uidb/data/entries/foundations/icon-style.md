---
id = "icon-style"
name = "Icon style"
tier = "foundations"
status = "adopted"
tokens = ["icon.family", "icon.weight", "icon.fill"]
component = "UiIcon"
specimen = "IconSet"
grounds = ["softCard"]
---
# Icon style: one family, Material Symbols Rounded, outlined (fill 0) at weight 300, the optical size following the icon size and the grade following the polarity (adopted 2026-12-22, research icon-style.md rounds 2 to 4).

Every icon in the shell, in the apps we dress and in the icon theme is one family drawn one way: Material Symbols Rounded, outlined, light. A solid icon next to an outlined one makes the interface look disconnected (the gear against the monitor in the Thunar sidebar was the example). The sizes of icons are the entry `icon-size`: 16 and 20.

## Follows
- Nothing: icon style is a foundation. The size scale and the entry `icon-size` (16 and 20) place the glyph in its box.

## Imposes
- The font `Material Symbols Rounded` (a variable font already installed as a system font), outlined (FILL 0), weight 300. No filled icon anywhere.
- The two fine axes (decided on the legibility prototype, option C): the optical size follows the size of the icon, `opsz = clamp(size, 20, 48)` (a 14px icon takes 20, a 24px icon 24), and the grade follows the polarity, `GRAD = -25` on a dark palette (Google documents a low grade for a light symbol on dark, to cut the glare) and 0 on a light one. Set them explicitly: the defaults differ between sources.
- One component draws it in QML: `UiIcon` (`objects/uidb/qml/ui/UiIcon.qml`: a glyph by its ligature name, a size, a colour, and the theme for the polarity). Anything outside QML (the icon theme, CSS) sets the same axes. The colour is the owner's: `fg` or `fgMuted` at rest, accent for the selected or the current state; never a different weight to say a state.
- An icon is never the only carrier of a meaning that matters: an icon-only control has an accessible name and a tooltip (see the icon tab).
- Strokes are light on purpose; the optical size already makes a small icon heavier. If legibility still needs it, the weight changes for all icons, never for one place.

## Drift
- The shell's own glyphs, `NotchGlyph.qml`: 69 vector paths drawn as filled shapes (the solid gear, star, bookmark, folder, lock, cloud...). They must be replaced by the font (or redrawn in the style).
- The `Lomo-Material` icon theme (`objects/lomo-ctl/rs/src/targets/icons.rs`) mixes filled and outlined symbolic icons (Thunar audit T2: filled home, Trash and File System against outlined Computer, Recent, Code and Documents; the general `PATH_HOME` is filled, `PATH_HOME_OUTLINE` outlined): all become outlined at weight 300 (the generated SVG paths must come from the outlined, light instance).
- Obsidian and the other chrome use the font at its default weight (400): to bring to 300.
- Not decided: a filled form for a selected or active state (Apple and Google suggest it; the user asked for one style), how many glyphs the shell really needs (the 69 paths may shrink).

## Snippet
```qml
UiIcon { name: "settings"; size: 16; color: theme.fgMuted }
// font: Material Symbols Rounded, weight 300 (Font.Light), FILL 0 (the font's default)
```
