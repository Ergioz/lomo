# Research: the scrollbar (across QML / `lomo-shell`, Obsidian, Thunar/GTK and LibreWolf): what our code does, what the systems say, and the question to prototype (living document, one section per round).

Feeds a future `scrollbar` entry (and `UiScrollbar`). Nothing here is a rule until the user adopts it.

## Round 1 (2026-12-23): census, systems, first question

### What our code does

- **Obsidian** (`objects/lomo-ctl/rs/src/targets/obsidian_notch.css:624-637`):
  - `::-webkit-scrollbar`: `width: 10px; height: 10px; background: transparent;` (note: `10px` is off the spacing list `3, 4, 6, 8, 12, 16, 24`).
  - `::-webkit-scrollbar-thumb`: `border: 3px solid transparent; border-radius: 6px; background-clip: padding-box; background-color: var(--n-track);` → **4px visible thumb** inside a 10px transparent track.
  - `:hover`: darkens/brightens to `--n-border-muted`, **does not widen**.
- **QML / `lomo-shell` / `uidb`**: **no custom scrollbar** anywhere (`ScrollBar` has 0 uses in `objects/*/qml/`).
- **LibreWolf** (`objects/librewolf/css/menus.css:49`): `scrollbar-width: none;` inside menus.
- **Thunar / GTK**: uses the default `adw-gtk3` overlay scrollbar (not yet overridden in `objects/thunar/css/thunar.css`).

### What the systems say

- **Apple HIG (macOS)**: thin pill-shaped **overlay** scrollbar that stays hidden until scrolling or pointer proximity, expanding on hover. Includes a system-wide accessibility override (*"Always show scrollbars"*) for persistent, wider bars.
- **GNOME / libadwaita (GTK 4)**: slim **overlay indicator** (`.overlay-indicator`) sitting over content with no reserved track space. Capsule thumb fades/widens on `.hovering` and `.dragging` (commonly `6px` rest → `10px` hover in GTK CSS themes).
- **Microsoft Fluent 2 (Windows 11)**: dynamic two-stage **overlay scrollbar**: thin minimal sliver (`4px–6px`) at rest, expanding smoothly to a wider grab target with a soft track on pointer hover. Maps to system High Contrast tokens when enabled.
- **Material Design 3**: pill-shaped, token-coloured thumb; on web/desktop emphasizes meeting WCAG target sizes for hit areas even when the visual thumb is thin.
- **CSS / Firefox constraint**: standard `scrollbar-width: thin | auto | none` and `scrollbar-color` do not animate width on hover; GTK4 and Electron/Obsidian (`::-webkit-scrollbar`) allow full styling.

### Questions, in the order to prototype (one per prototype)

1. **Form of the scrollbar (at rest and hover)**: slim expanding overlay (4px → 6px, no track), today's Obsidian fixed 4px in 10px, always-visible 6px thumb with a subtle track, or hidden until hover/scroll?
2. After the form is chosen: thumb opacity/contrast in dark and light (measured with `lomo uidb contrast`), and minimum thumb length (e.g., `24px` or `30px` on the size scale).

### Candidates for prototype 1 (`scrollbar`)

Drawn inside a real list card (`softCard`, radius 16, padding 6) holding 4 real `UiListRow`s (`Wi-Fi`, `Bluetooth`, `Night light`, `Sound`), with the scrollbar sitting along the right edge (interactive on hover):

- **A: slim overlay (`4px` → `6px` on hover, no track)** — Principle: Apple / GNOME / Fluent 2 expanding overlay. Transparent track, `4px` rounded thumb (`fgMuted` at 0.40) at rest, expands to `6px` (0.65) on hover/drag inside a `12px` hit area. Cost: slightly subtler than a tracked bar; width animates on hover.
- **B: today (`4px` visible in `10px` track, fixed width)** — Baseline from `obsidian_notch.css`. Breaks the spacing list (`10px` track, `3px` border) and never widens on hover. Cost: smaller visual target on hover than A.
- **C: tracked `6px` thumb (always visible)** — Principle: always-discoverable / classic desktop usability (macOS "Always show" mode). `8px` `softDeep` track with a `6px` thumb (`fgMuted` at 0.45 → 0.70 on hover). Cost: visually heavier; permanently takes `8–12px` along the right edge of narrow notch panels.
- **D: auto-hide (`0px` idle → `4px` on hover/scroll)** — Principle: pure content-first overlay (macOS default, LibreWolf menus). Clean edge at rest, thumb appears only when hovering or scrolling. Cost: hides scrollability when idle — the user cannot tell there is more content below.

### Not verified

- Exact resting/hover pixel widths of the latest GNOME libadwaita default theme stylesheet (varies slightly by release; commonly 3–6px rest, 6–10px hover in community docs).
- Whether `adw-gtk3` in Thunar exposes the same `.overlay-indicator` hover transition as GTK4 libadwaita.
- Contrast ratio of translucent `fgMuted` thumbs against `softCard` in light themes (`lomo uidb contrast` does not have a scrollbar pair yet).

### Sources

- GTK 4, [CSS overview / Scrollbar](https://docs.gtk.org/gtk4/css-overview.html)
- Chrome for Developers, [CSS scrollbar-color and scrollbar-width](https://developer.chrome.com/docs/css-ui/scrollbar-styling)
- Microsoft Fluent 2 / Windows 11, [Overlay scrollbars](https://learn.microsoft.com/en-us/windows/apps/design/controls/scroll-controls)
- Fedora Docs, [GTK / Firefox scrollbar styling](https://docs.fedoraproject.org/en-US/quick-docs/)

## Round 2 (2026-12-23): decision, D (auto-hide overlay)

The user chose **D**: an **auto-hiding 4px overlay thumb** (`fgMuted` at `0.55` opacity, `radius: 2`, no track) inside a `12px` hit area on the right edge; **completely hidden at rest**, fading in (`140 ms OutCubic`) on hover or while scrolling.

Created `data/entries/atoms/scrollbar.md` (`adopted`), `qml/ui/UiScrollbar.qml`, and `qml/specimens/ScrollbarSpec.qml`. Deleted the prototype (`data/prototypes/scrollbar.md`) and its specimen (`qml/prototypes/ScrollbarShapes.qml`).

What it costs: **scrollability is hidden at rest** — the user cannot tell a list has more items below until they hover or start scrolling; CSS-only targets (LibreWolf) have limited hover/fade animation support compared to QML and GTK4.
