# Research: the tag (non-clickable metadata/category/status label in a header, such as the tier and status chips of `uidb`): what our code does, what the systems say, and the question to prototype (living document, one section per round).

Feeds a possible `tag` entry (or confirms reusing `notice` / plain text). Nothing here is a rule until the user adopts it. Came out of `notice` research round 2 (2026-12-22): `notice` decided that a state at the right of a row has **no capsule** (6px dot + word), leaving the tier and status chips in `uidb`'s own window undecided.

## Round 1 (2026-12-23): census, systems, first question

### What our code does

- `objects/uidb/qml/UiDbBlock.qml:35-48`: inline `Chip` component used for `tier` (`foundations`, `atoms`, `controls`) and `status` (`adopted`, `draft`) next to the entry title:
  - `height: 22` (compact step of the size scale)
  - `width: t.implicitWidth + 14` (`hPad: 7` — **off the spacing list** `3, 4, 6, 8, 12, 16, 24`)
  - `radius: 11` (full capsule)
  - `color: chrome.softDeep`, text `10px`, `chrome.fgMuted`, no outline, not clickable.
- `objects/uidb/qml/UiDbProto.qml:50-57`: inline `"open"` capsule next to the prototype title:
  - `height: 22`, `hPad: 7`, `radius: 11`
  - `color: chrome.softAccent`, text `10px`, `chrome.accent`, not clickable.
- `objects/uidb/qml/ui/UiNotice.qml`: the already-adopted `notice` atom (6px dot in tone + `10px` `fgMuted` word, gap `6`, no capsule, no fill, no border).

### What the systems say

- **Atlassian Design System**: splits three concepts strictly:
  - **Lozenge**: non-numeric, non-clickable status text (e.g., *In Progress*, *Done*).
  - **Tag**: visually labels/categorises metadata and keywords.
  - **Badge**: strictly numeric counts/tallies, never text status.
- **IBM Carbon**: **Read-only Tag** is explicitly non-clickable, non-interactive, and excluded from keyboard tab order (distinct from *dismissible* or *selectable* tags).
- **Microsoft Fluent 2**: **non-dismissible/non-interactive Tag** for immutable categories; *pill* is strictly a geometric shape token (`9999px` radius), not a component name.
- **Material Design 3**: uses **Chips** (primarily interactive) and **Badges** (dots or short numeric counts on icons/nav); no dedicated static metadata pill.
- **Apple HIG / GNOME HIG**: avoid dedicated tag/pill components in core UI guidelines, preferring plain muted text labels or inline status text.
- **Visual distinction between static tags and interactive chips/buttons** (accessibility and design-system guidance):
  - **Static tags** are commonly drawn with a **softer rectangular radius (4–8px)** and a subtle flat fill (no hover, no focus, no tab stop), keeping them visually distinct from pill-shaped or interactive controls.
  - **Accessibility**: non-interactive tags and badges must **not** receive keyboard focus and must never rely on colour alone to convey meaning.

### Questions, in the order to prototype (one per prototype)

1. **Form of a static tag in a header row**: should metadata like `controls`, `adopted`, `open` stay in a container (rounded rect vs capsule), become plain text, or reuse `UiNotice`?
2. Only if a container tag is chosen: whether semantic tones (`accent`, `success`, `warning`, `danger`) use tinted fills (`softAccent`, etc.) or stay neutral `softDeep` with a dot/text colour.

### Candidates for prototype 1 (`tag`)

Drawn in a real `uidb` header card (`softCard`, radius 16, padding 16, spacing 8 — matching `UiDbBlock.qml`), with two lines per card:
- Line 1: `Button` (`17 bold`) + `button` (`11 mono muted`) + `controls` + `adopted`.
- Line 2: `Open proto` (`17 bold`) + `open` status + a real `UiButton` (`Edit`, `dense: true`, `26 high`) so you can compare the non-clickable tag directly beside a real button.

- **A: soft rounded rectangle (`radius: 6`, `hPad: 8`)** — Principle: Atlassian / Carbon / static-tag convention (smaller radius separates flat metadata from capsule/pill shapes, `hPad: 8` fixes the spacing-list drift). `height: 22`, `softDeep` fill, `fgMuted` 10px text; `"open"` uses `softAccent` + `accent`. Cost: adds a container atom alongside `notice` (and keeps the `accent` tint for `"open"`).
- **B: today (full capsule, `radius: 11`, `hPad: 7`)** — Baseline from `UiDbBlock.qml` and `UiDbProto.qml`. Breaks two rules: `hPad: 7` is off the spacing list and `radius: 11` is a full capsule. Cost: reads slightly more like a pill button and keeps the off-list padding.
- **C: plain text, no container** — Principle: Apple HIG / GNOME minimalism and `notice` (metadata never dresses up like a button). `controls · adopted` in `fgMuted` 10px; `"open"` uses `accent` 10px bold. Cost: lower scannability in a dense header row; tier and status visually merge with the mono id.
- **D: reuse `UiNotice` for status, plain text for tier** — Principle: zero new atoms (the database already has `notice` for status words). `controls` is plain `fgMuted` 10px; `adopted` and `open` use `UiNotice` (6px dot + word). Cost: `UiNotice` was designed for the trailing slot of a list row, not a header row; neutral vs accent dot needs checking.

### Not verified

- Exact border-radius and padding tokens of Atlassian's Lozenge and Carbon's Read-only Tag against their latest official CSS/spec pages (values above are summarized from documentation excerpts).
- Contrast of `accent` text on `softAccent` for the `"open"` tag in light themes (`lomo uidb contrast` does not have a `tag` pair yet).

### Sources

- Atlassian Design System, [Lozenge](https://atlassian.design/components/lozenge/examples), [Tag](https://atlassian.design/components/tag/examples), [Badge](https://atlassian.design/components/badge/examples)
- IBM Carbon, [Tag](https://carbondesignsystem.com/components/tag/usage/)
- Microsoft Fluent 2, [Tag](https://fluent2.microsoft.design/components/web/react/tag/usage), [Badge](https://fluent2.microsoft.design/components/web/react/badge/usage)
- Material Design 3, [Chips](https://m3.material.io/components/chips/overview), [Badges](https://m3.material.io/components/badges/overview)
- Apple HIG, [Labels](https://developer.apple.com/design/human-interface-guidelines/labels)

## Round 2 (2026-12-23): decision, C (plain text, no container, no tag atom)

The user chose **C**: static, non-clickable metadata in a header row (like `tier` and `status` in `uidb`) is **plain 10px text with no container and no capsule** (`controls · adopted` in `fgMuted`; `"open"` in `accent` semibold). No separate `tag` atom or component is created.

Applied directly to `UiDbBlock.qml` (removed the inline `Chip` component, replaced with plain `fgMuted` text separated by `·`) and `UiDbProto.qml` (replaced the `"open"` capsule with plain `accent` text), and recorded in `data/entries/atoms/notice.md`. The prototype (`data/prototypes/tag.md`) and its specimen (`qml/prototypes/TagShapes.qml`) were deleted.

What it costs: lower visual separation next to the monospace id (`button`) in a dense header row; if a future app genuinely needs distinct colour-coded category tags (e.g., Obsidian), it returns to the backlog as a new prototype.
