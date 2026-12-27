---
id = "cover-plate"
name = "Cover plate"
tier = "atoms"
status = "adopted"
tokens = ["color.softCard", "color.fg", "color.fgMuted", "space.6", "space.12", "radius.inner"]
component = "UiCoverPlate"
specimen = "CoverPlates"
grounds = ["softCard"]
---
# Cover plate: title and detail over a photo sit on an opaque `softCard` plate (`r4`) 6 from the edges, with the waveform inside it, never on a scrim; a long title scrolls once, then elides (adopted 2026-12-26, options B of cover-scrim and cover-pill and D of cover-marquee, research cover-scrim.md).

Text read over a picture the theme does not control, such as the title and artist on the media hero cover.

## Follows
- Radius: `4` (the floor) inside the hero (`r6`, inset 6); the hero takes the section radius `6` inside the card (`r12`, padding 6) (2026-12-26, option A of the captures).
- Spacing: 6 from the cover's left and bottom edges; padding 6 vertical and 12 horizontal; 3 between the two lines, 12 between the text and the waveform.
- Waveform: entry `waveform`, at the right of the plate, centred on its height.
- Flat surfaces: no gradient (kit decision 13 has no exception for photos) and no translucency.

## Imposes
- The plate is opaque `softCard`, so the text is `fg` and `fgMuted` of the theme, never fixed white: the contrast does not depend on the cover (`lomo uidb contrast 'label muted on the card'`: 5.98 to 8.30, the title 15.90 to 17.53).
- As wide as the longer line plus 24, plus 33 for the waveform (21 wide and its 12 gap), at most the cover's width minus 12; a longer line elides.
- A title that does not fit scrolls once: after 1.2 s, one way at 30 px per second with a second copy 24 behind, then rests elided. It plays again when the title changes, when the plate becomes visible and when the pointer enters it. Never an endless marquee (WCAG 2.2.2). The second line never scrolls.
- One plate per cover: the waveform never gets a second box or a translucent pill.
- Bottom left corner of the cover.
- Only over artwork. With no cover the text stays on the card with no plate.
- Never a full-width band or a scrim over the photo.

## Drift
- `IslandMediaPanel.qml` uses `UiCoverPlate` over artwork (migrated 2026-12-26); without artwork the waveform keeps a `softIconWell` box at the top right.
- From the keys the title scrolls again each time they arrive on the scrubber (2026-12-27, option A).
- The component is `objects/uikit/qml/ui/UiCoverPlate.qml`.

## Snippet
```qml
UiCoverPlate {
    theme: theme
    x: 6
    anchors.bottom: parent.bottom
    anchors.bottomMargin: 6
    maxWidth: parent.width - 12
    title: "Paper Harbour"
    detail: "The Lantern Keepers"
    playing: true
    animate: panelOpen
}
```
