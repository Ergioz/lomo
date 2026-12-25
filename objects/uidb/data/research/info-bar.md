# Research: the info bar (inline contextual banner with a short message and an action button, e.g. Thunar's Trash bar, offline/read-only notice, warning strip): what our code does, what the systems say, and the question to prototype (living document, one section per round).

Feeds a future `info-bar` entry (and `UiInfoBar`). Nothing here is a rule until the user adopts it. Came from `.scratch/thunar/audit.md` T6.

## Round 1 (2026-12-23): census, systems, first question

### What our code does

- **Thunar T6** (`.scratch/thunar/audit.md`): the Trash info bar is a **full-bleed rectangle** with no radius and no inset (covers the window gap), with plain text plus one filled well button.
- **QML / `lomo-shell` / `uidb`**: **0 info-bar components** today.
- **Existing semantic tokens** (`objects/uikit/qml/NotchTheme.qml:146-152`): `softAccent`, `softSuccess`, `softWarning`, `softDanger` already exist as pre-composited opaque fills on `softCard`.

### What the systems say

- **GNOME (`AdwBanner`)**: compact horizontal strip with message and optional action button (default gray or suggested accent style); full-bleed inside a view header.
- **Microsoft Fluent 2 (`MessageBar`)**: inline container with `4–8px` radius, leading status icon, concise text, optional inline action button, and semantic tinted fills (`Neutral`, `Info`, `Success`, `Warning`, `Error`).
- **IBM Carbon (`InlineNotification`)**: inline banner (`min-height ~48px`), sharp/minimal radius, **left accent stripe**, leading icon, message, ghost/link action button, optional dismiss `×`.
- **Material 3 (`Banner`)**: non-modal inline strip with message and up to 2 text/outlined actions; tonal container fills mapped to semantic roles.

### Questions, in the order to prototype (one per prototype)

1. **Container form and tone placement**: neutral `softCard` with toned icon, soft-tinted semantic fill (`softDanger` / `softWarning` / `softAccent`), neutral `softCard` with `2px` left stripe (echoing `list-row` / Carbon), or today's full-bleed rectangle (Thunar T6)?
2. After the form is chosen: optional dismiss icon button (`UiIconButton`), and exact vertical padding / wrapping rules for longer two-line messages.

### Candidates for prototype 1 (`info-bar`)

Drawn inside a small window frame (`bg` surface, padding `6`, spacing `6`) with the Trash info bar (`"12 items in Trash"`, `UiButton` `"Empty"` `danger: true`, `dense: true`) sitting directly above a `softCard` content block containing two `UiListRow`s (`notes.md`, `archive.zip`):

- **A: neutral card (`softCard`, `r12`, toned `16px` icon)** — Principle: quiet flat card; tone lives only on the leading icon so the window stays calm. Cost: lower urgency signal for warnings/errors compared to a tinted fill.
- **B: soft-tinted card (`softDanger` / `softWarning` / `softAccent`, `r12`)** — Principle: Fluent 2 `MessageBar` / Material 3 tonal alert using `NotchTheme`'s existing `soft*` fills. Cost: adds a tinted strip above the list (louder than neutral).
- **C: neutral card + `2px` left stripe (`softCard`, `r12`)** — Principle: IBM Carbon `InlineNotification` merged with our own `2px` line language (`list-row`, `select`). Cost: could momentarily resemble the `2px` left focus line of a current row.
- **D: today (full-bleed rectangle, `r0`, no inset)** — Baseline from Thunar T6. Touches the window edges with zero corner radius and covers the gap above the list.

### Not verified

- Contrast of `fg` text and `UiButton` (`softDeep` fill) on `softDanger` / `softWarning` in light themes (`lomo uidb contrast` does not have `info-bar` pairs yet).
- Whether GTK3 `infobar` in Thunar accepts border-radius and outer margins cleanly without clipping.

### Sources

- GNOME libadwaita, [AdwBanner](https://gnome.pages.gitlab.gnome.org/libadwaita/doc/main/class.Banner.html)
- Microsoft Fluent 2, [MessageBar](https://fluent2.microsoft.design/components/web/react/core/messagebar/usage)
- IBM Carbon, [InlineNotification](https://carbondesignsystem.com/components/notification/usage/)
- Material Design 3, [Banners](https://m3.material.io/components/banners/overview)

## Round 2 (2026-12-23): decision, A (neutral `softCard`, toned `16px` icon)

The user chose **A**: a neutral **`softCard`** strip (`38` high, `radius: 12`, `pad 6/8`) where the semantic tone lives **only on the leading `16px` icon** (and on the button label when `actionDanger: true`). No semantic tinted fill, no left stripe, no full-bleed edges.

Created `data/entries/containers/info-bar.md` (`adopted`), `qml/ui/UiInfoBar.qml`, and `qml/specimens/InfoBars.qml`. Deleted the prototype (`data/prototypes/info-bar.md`) and its specimen (`qml/prototypes/InfoBarShapes.qml`).

What it costs: lower urgency signal for critical errors/warnings compared to a tinted strip (`softDanger` / `softWarning`); relies on the `16px` coloured icon and concise wording to stand out above the list.
