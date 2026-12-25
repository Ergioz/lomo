# Research: file and folder icons (Thunar T3 icon view and future file pickers): what our code does, what the systems say, and the question to prototype (living document, one section per round).

Feeds a future `file-folder-icons` entry (and the `Lomo-Material` icon theme generator in `objects/lomo-ctl/rs/src/targets/icons.rs`). Nothing here is a rule until the user adopts it. Came from `.scratch/thunar/audit.md` T3.

## Round 1 (2026-12-23): census, systems, first question

### What our code does

- **Thunar T3 (Icon view)** (`.scratch/thunar/audit.md`): **`64px` folders** in a **saturated accent tone** outweigh every other element in the window. Hidden folders use a second, duller tone.
- **Generator** (`objects/lomo-ctl/rs/src/targets/icons.rs`): generates the `Lomo-Material` theme with Material 3 folders, Material Symbols Rounded UI icons, and custom `lomo-app-*` icons.
- **Contrast with Obsidian**: Obsidian uses only small, quiet monochrome glyphs (`icon-style`: outlined, weight `300`).
- **Adopted `icon-style`** (`data/entries/foundations/icon-style.md`): one family, **Material Symbols Rounded, outlined (`fill 0`) at weight `300`**.

### What the systems say

- **GNOME / Adwaita**: static calm blue/slate folder tone; hidden files do not use a separate icon shape, relying instead on subtle opacity/ordering.
- **Material Symbols**: single variable font family supporting outlined (`FILL: 0`) and filled (`FILL: 1`) monochrome glyphs tinted with UI semantic colors.
- **Obsidian / quiet productivity UIs**: monochrome muted glyphs so filenames and hierarchy stay louder than the chrome.

### Questions, in the order to prototype (one per prototype)

1. **Folder tone and form**: `softAccent` rounded tile holding an outlined `accent` `folder` glyph, bare monochrome outlined `folder` glyph (`fgMuted`), soft-tinted flat folder silhouette (`softAccent` fill with `accent` top bar), or today's `64px` saturated solid `accent` folder (Thunar T3)?
2. After tone/form is chosen: default grid icon size (`48px` vs `64px` vs `38px`) and exact hidden-folder cue (`0.5` opacity matching `disabled` vs dashed/muted tone).

### Candidates for prototype 1 (`file-folder-icons`)

Drawn inside a `softCard` block (`r12`, `pad 12`) showing 3 folders (`Documents`, `Pictures`, `.config` hidden at `0.5` opacity) with `11px` centered labels below. Candidates A, B, C use a `48px` container; `D: today` uses `64px` saturated `accent` to match Thunar T3:

- **A: `softAccent` tile + outlined `accent` glyph (`48px`)** — Principle: reuses our `softAccent` container tone and outlined `UiIcon` (`icon-style`). Calm, modern, clearly distinguishable from files without shouting. Cost: looks slightly more like an app tile than a classic folder silhouette.
- **B: bare outlined glyph (`48px`, `fgMuted`)** — Principle: Obsidian-like quietness and strict `icon-style` adherence. Filenames carry all the visual weight. Cost: slower visual scan between folders and files in large grids.
- **C: flat muted folder silhouette (`48px`, `softAccent` fill + `accent` tab)** — Principle: keeps the unmistakable folder shape of a file manager while dropping the harsh full saturation. Cost: requires generating custom SVGs in `icons.rs` (already what `Lomo-Material` does).
- **D: today (Thunar T3: `64px` saturated solid `accent`)** — Baseline from audit. Oversized and saturated; dominates the entire window.

### Not verified

- Exact Thunar GTK3 zoom step mapping (`48px` vs `64px`) across monitor scale `1.25`.
- Whether `softAccent` tiles or folders meet comfortable distinction against `softCard` in all light themes (`Ocean`, `Ember`, `Forest`).

### Sources

- Google Fonts, [Material Symbols](https://fonts.google.com/icons?icon.query=folder)
- GNOME HIG, [Icons and Artwork](https://developer.gnome.org/hig/guidelines/ui-icons.html)
- Lomo icon generator, [icons.rs](../../../lomo-ctl/rs/src/targets/icons.rs)

## Round 2 (2026-12-23): decision, A (`48x48` `softAccent` tile + outlined `24px` `accent` glyph)

The user chose **A**: folders in icon views use a **`48x48` `softAccent` rounded tile (`radius: 12`)** holding an outlined **`24px` `accent` Material Symbols glyph**. Hidden folders reuse the same tile and glyph at **`0.5` opacity** (no second duller color).

Created `data/entries/atoms/file-folder-icons.md` (`adopted`), `qml/ui/UiFolderIcon.qml`, and `qml/specimens/FileFolderIcons.qml`. Removed `file and folder icons` from `data/backlog.md` and deleted the prototype (`data/prototypes/file-folder-icons.md`) and its specimen (`qml/prototypes/FileFolderIconShapes.qml`).

What it costs: slightly less like a classic desktop folder silhouette than option C, traded for full visual harmony with `softAccent` and `icon-style`.
