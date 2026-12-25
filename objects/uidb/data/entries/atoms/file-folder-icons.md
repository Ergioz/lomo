---
id = "file-folder-icons"
name = "File and folder icons"
tier = "atoms"
status = "adopted"
tokens = ["color.softAccent", "color.accent", "color.fgMuted"]
component = "UiFolderIcon"
specimen = "FileFolderIcons"
grounds = ["softCard"]
---
# File and folder icons: a `48x48` `softAccent` rounded tile (`radius: 12`) holding an outlined `24px` `accent` Material Symbols glyph; hidden items dim to `0.5` opacity (adopted 2026-12-23, option A of the file-folder-icons prototype, research file-folder-icons.md).

Replaces large saturated solid folders in icon views (Thunar T3) with a calm, flat tile that reuses `softAccent` and `icon-style` (outlined Material Symbols Rounded).

## Follows
- Icon style: outlined Material Symbols Rounded (`UiIcon`), weight `300`.
- Palette: `softAccent` tile fill, `accent` glyph, `fg` label (`fgMuted` when hidden).
- Opacity: `0.5` for hidden items (matching disabled dimming rather than inventing a second color).

## Imposes
- Default grid folder tile is `48x48`, `radius: 12` (`size / 4`), centered `24px` glyph (`size / 2`).
- No saturated solid `accent` folder fills in icon views.
- Hidden folders keep the same tile and glyph at `0.5` opacity.

## Drift
- `objects/lomo-ctl/rs/src/targets/icons.rs` (`Lomo-Material`) still generates `64px` saturated solid folders and a separate duller hidden-folder tone (Thunar T3).
- `UiFolderIcon` moves to `objects/uikit/qml/` at migration.

## Snippet
```qml
UiFolderIcon { theme: theme; icon: "folder"; hidden: isHidden }
```
