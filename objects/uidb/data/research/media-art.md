# Research: media art (album covers, theme previews, idle notch chip): what our code does, rules that govern it, and the question to prototype (living document, one section per round).

Feeds a future `media-art` entry (and `UiMediaArt`). Nothing here is a rule until the user adopts it. Came from the notch inventory in `objects/uidb/data/backlog.md`.

## Round 1 (2026-12-23): census, rules, first question

### What our code does

- **Shared component** (`objects/uikit/qml/NotchMediaArt.qml`):
  - Masked rounded image using `MultiEffect` at `2x` DPR mask texture so small chips stay crisp.
  - Defaults to `radius: 4`, no built-in placeholder (`visible: art.ready` — renders nothing when `source` is empty or loading).
  - Used across `Island.qml` (idle notch chip), `IslandMediaPanel.qml` (expanded album art), `IslandThemePanel.qml`, and `IslandThemeStudio.qml` (carousel).

### Adopted rules that govern it

- **`radius.md`**: concentric radius derived from parent (`r6` inside a notch `softCard` `r12` with `pad 6`; `r4` inside smaller wells/chips).
- **`icon-style.md`**: outlined Material Symbols Rounded (`UiIcon`) for placeholder glyphs.
- **Flat borderless surfaces**: no `1px softBorder` around tiles/cards.

### Questions, in the order to prototype (one per prototype)

1. **Empty/loading placeholder and corner radius**: `softIconWell` + muted outlined `music_note` (`r6`), `softAccent` + `accent` outlined `music_note` (`r6`, echoing `UiFolderIcon`), `softDeep` + `1px softBorder` + muted glyph (`r6`), or today's `NotchMediaArt` (`r4`, renders nothing when empty)?

### Candidates for prototype 1 (`media-art`)

Drawn inside a notch `softCard` (`r12`, `pad 6`, `276px` wide) showing two `48x48` slots side by side with track text: **loaded cover** (simulated gradient artwork) and **empty/missing cover**:

- **A: `softIconWell` + muted `UiIcon` (`r6`)** — **Most uniform** with adopted rules: concentric `r6` inside notch `r12`/`pad 6`, flat borderless `softIconWell`, quiet `fgMuted` outlined `UiIcon` so missing artwork stays calm.
- **B: `softAccent` + `accent` `UiIcon` (`r6`)** — Reuses `UiFolderIcon`'s exact tile grammar (`softAccent` + `accent` glyph). Cost: missing media art carries accent saturation even when nothing is playing.
- **C: `softDeep` + `1px softBorder` + muted `UiIcon` (`r6`)** — Gives missing artwork a subtle framed edge. Cost: reintroduces `1px softBorder`.
- **D: today (`NotchMediaArt`, `r4`, blank when empty)** — Baseline: renders nothing when `source` is empty or loading, forcing every owner to build its own fallback.

### Not verified

- Whether a `20px` placeholder glyph scales cleanly across `16px` idle notch chips (where `10px` micro glyph or plain solid fill may be needed).

## Round 2 (2026-12-23): decision, A (`softIconWell` + muted outlined `UiIcon`, `r6`)

The user chose **A**: concentric `r6` rounded artwork (inside notch `r12`/`pad 6`, `r4` on compact chips) with a built-in flat borderless **`softIconWell`** + muted outlined **`UiIcon`** fallback (`20px` on `48px` covers) when `source` is empty or loading.

Created `data/entries/atoms/media-art.md` (`adopted`), `qml/ui/UiMediaArt.qml`, and `qml/specimens/MediaArts.qml`. Removed `media art` from `data/backlog.md` and deleted the prototype (`data/prototypes/media-art.md`) and its specimen (`qml/prototypes/MediaArtShapes.qml`).

What it costs: callers that previously wanted a custom placeholder tint lose per-callsite styling; traded for one calm, uniform media fallback across Media, Theme, and the idle notch.
