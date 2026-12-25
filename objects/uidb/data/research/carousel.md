# Research: the carousel (Theme Studio wallpaper/scheme switcher): what our code does, what the systems say, and the question to prototype (living document, one section per round).

Feeds a future `carousel` entry (and `UiCarousel`). Nothing here is a rule until the user adopts it. Came from `objects/uidb/data/backlog.md` (Theme panel, Studio).

## Round 1 (2026-12-23): census, systems, first question

### What our code does

- **Theme Studio** (`objects/notch/notchtheme/qml/IslandThemeStudio.qml:20-112`):
  - Center active card: `214 x 108`, `radius: 14` (breaks notch card `r12`), `border.width: focused ? 1.5 : 1` (`theme.accent` / `theme.softBorder`).
  - Prev / Next cards: `190 x 92`, `radius: 10`, clipped off the left/right edges, `opacity: hovered ? 0.72 : 0.44`.
  - No page indicator (dots or lines) and no prev/next buttons.
- **Other usages**: **0** other carousels in `objects/`.

### What the systems say

- **Material 3 (`Carousel`)**: defines **center-aligned hero** (one large center item flanked by two smaller peeking items, `8dp` gap) and **uncontained** (uniform-size items scrolling past the container edge, `8dp` gap).
- **GNOME / libadwaita (`AdwCarousel`)**: full-width paginated view paired with **`AdwCarouselIndicatorDots`** (active dot enlarged/opaque) or **`AdwCarouselIndicatorLines`** (active capsule wider/opaque).

### Questions, in the order to prototype (one per prototype)

1. **Layout and focus cue**: center-hero with flat peeking sides (`r12` / `r6`, gap `6`, `2px` bottom accent line + dots), uniform uncontained cards (equal `r12`, gap `6`, `2px` bottom accent line + dots), single full-width hero (`r12`) with dense `UiIconButton` chevrons + line indicator, or today's `IslandThemeStudio` (`r14` + `1.5px` border + overlapping `r10` faded sides, no indicator)?
2. After layout is chosen: indicator style (`dots` vs `lines` vs `none`) and keyboard/wheel step behavior.

### Candidates for prototype 1 (`carousel`)

Drawn inside a `312px` notch surface (`bg`) showing 3 abstract theme preview cards (Ocean active, Ember prev, Forest next) with focus active:

- **A: center-hero + peeking sides (`r12`, gap `6`, `2px` line + dots)** — Principle: Material 3 center-aligned hero adapted to our flat notch `r12` radius, `6px` gap, and `2px` bottom accent focus line (`tab` / `text-field`). Cost: side cards show less content than full width.
- **B: uniform uncontained (`r12`, gap `6`, `2px` line + dots)** — Principle: Material 3 uncontained layout — equal-height cards with no shrinking, calmer horizontal rhythm. Cost: weaker spotlight on the active item.
- **C: single hero + chevrons + line indicator (`r12`)** — Principle: GNOME `AdwCarousel` — widest active preview, explicit click targets (`UiIconButton` `dense: true`), zero clipped side cards. Cost: cannot preview neighbors at a glance.
- **D: today (`IslandThemeStudio`)** — Baseline: `r14` center card with `1.5px` accent border, overlapping `r10` faded sides (`0.44` opacity), no indicator. Breaks `radius` and flat-borderless rules.

### Not verified

- Exact dot/capsule dimensions in `AdwCarouselIndicatorDots` / `AdwCarouselIndicatorLines` (GNOME exposes no spacing API; governed by theme CSS).
- Touch/wheel gesture physics in Quickshell `Flickable` vs click-to-step inside `IslandThemeStudio`.

### Sources

- Material Design 3, [Carousel — Overview](https://m3.material.io/components/carousel/overview)
- Material Design 3, [Carousel — Specs](https://m3.material.io/components/carousel/specs)
- GNOME libadwaita, [AdwCarousel](https://gnome.pages.gitlab.gnome.org/libadwaita/doc/main/class.Carousel.html)
- GNOME libadwaita, [AdwCarouselIndicatorDots](https://gnome.pages.gitlab.gnome.org/libadwaita/doc/main/class.CarouselIndicatorDots.html)

## Round 2 (2026-12-23): decision, A without focus line

The user chose **A without the focus line**: a center-hero card (`r12`) flanked by `r8` peeking neighbors (`gap: 6`, opacity `0.55`), completely borderless with no bottom `2px` focus line, and a centered dot/capsule indicator below (`12x4` `accent` active capsule, `4x4` `fgMuted` at `0.4` opacity inactive dots).

Created `data/entries/containers/carousel.md` (`adopted`), `qml/ui/UiCarousel.qml`, and `qml/specimens/Carousels.qml`. Removed `carousel` from `data/backlog.md` and deleted the prototype (`data/prototypes/carousel.md`) and its specimen (`qml/prototypes/CarouselShapes.qml`).

What it costs: keyboard focus on the carousel row is signaled by the panel's own focus flow rather than a line or border on the card itself; revisit if keyboard navigation loses track of the carousel.
