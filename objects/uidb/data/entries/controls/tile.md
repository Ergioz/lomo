---
id = "tile"
name = "Tile"
tier = "controls"
status = "adopted"
tokens = ["size.large", "radius.card", "color.softCard", "color.softAccent"]
component = "UiTile"
specimen = "Tiles"
grounds = ["bg"]
---
# Tile: a card that is itself a toggle (Wi-Fi, Bluetooth, VPN), 38 high on one line: icon well, title over status, optional chevron (adopted 2026-12-23: layout, height, tone marker, icon well and power hold sweep decided).

A tile switches one thing on or off with a click on its body and, when it has a chevron, opens that thing's sub-view with a click on the chevron. It shows the state in words (the status) and in colour (the soft accent fill). Use a tile for a few connectivity or mode toggles shown as a block; use a list row with a switch (entry `list-row`, `switch`) when the toggles are many or have a long name, and a button for an action that does not stay on.

## Follows
- Size scale: height 38 (the large step: 26 of text plus 2 x 6, a title of 11 over a status of 10).
- Corner radius: 12, a card in the notch (the code today has 14).
- Spacing: inset 8 at the left and right, 8 between the well and the text, 6 between tiles of one block.
- Icon size: the glyph is 16 in a well of 22 (radius 8).
- Interaction states: the current item (pointer or keys, the same look) is a tone only, no line (chosen 2026-12-23, option A of the tile-marker prototype; an accepted exception like the button and the segments): `softHover` on an off tile, the soft accent mixed with 8 percent of `fg` on an on tile; pressed is a 10 percent layer of `fg` and 0.98; disabled is 0.5 and takes the pointer and the keys away.

## Imposes
- One line: an icon well of 22 at the left, the title (11 semibold, `fg`) over the status (10 medium, `fgMuted`, accent when on), a 16 chevron at the right when the tile opens a sub-view (`drillable`).
- Two tiles share a row (the width is half the row minus 3, with 6 between) or one fills it.
- On (the well chosen 2026-12-23, option C of the tile-well prototype): a `softAccent` fill, the well in `softAccentFill` with an `accent` glyph, the status in accent; no button or tile is filled with solid accent (the switch track is, by its own entry). Off: `softCard`, the well `softIconWell`, the glyph `fgMuted`. The glyph on the stronger well is 5.29:1 dark and 3.73:1 light (Ocean), over the 3 a glyph needs.
- The status is one short word or a name, cut with an ellipsis; a state the user must see is the status, never only the colour.
- The click on the body toggles; the chevron has its own 30 wide target and opens the sub-view; Return and Space toggle, Right opens the sub-view.
- Chevron hover pill (chosen 2026-12-24, option B of the `tile-chevron` prototype, research `tile-chevron.md`): quiet at rest (bare `16px` `chevron_right`). Hovering the `30px` chevron target shows a `22×22` `radius: 8` pill centered behind the chevron (symmetric with the left icon well, `5px` from the right edge so the `16px` glyph sits `8px` from the edge) and lights **only** the pill, not the tile body: `fg@0.18` when the tile is on (`1.69–1.70:1` dark, `1.44:1` light against `softAccent`), `fg@0.16` when off (`1.54–1.56:1` dark, `1.39–1.40:1` light against `softCard`). Raised from `softAccentFill`/`softDeep` (`1.15:1` light / `1.06:1` dark) after live check. No `1px` vertical divider line (keeps `interaction-states` hairline-free).
- Power tile (an action that runs on a hold of 750 ms, 2026-12-23, option A of the tile-hold prototype): the same tile at 38, with no chevron; the status line says how it runs (Instant, Hold 0.75s, Holding...); a dangerous one (Reboot, Shutdown) has the glyph and the status in `danger` on the neutral fill (the danger rule of the button); the hold is a fill sweeping from the left edge over 750 ms, `softDangerFill` for a danger tile and `softAccentFill` for the others (`holdProgress` 0 to 1; the owner runs the timer). Lock and ReLomo are no longer accent tiles: an action has no accent fill. The rest look of these tiles (neutral, red glyph and status) applies the button rules and is not confirmed one by one.

## Drift
- `NotchTile` is 64 high with the icon over the text, radius 14, a 26 icon well with a solid accent fill when on (the entry has `softAccentFill` and an accent glyph), a chevron button in a 22 tile with hover tile of its own, a 1.5px accent ring for the keyboard focus and 0.45 for unavailable: all against this entry. The panels that use it (Battery control; the gallery) get shorter by 26 per row of tiles.
- Not decided: nothing is open for the tile. The Power tab of the Battery panel (`IslandBatteryPower.qml`, tile 60, radius 14, well 36, a 1.5px focus ring) follows at migration.

## Snippet
```qml
Row { spacing: 6
    UiTile { width: (parent.width - 6) / 2; theme: theme; icon: "wifi"; title: "Wi-Fi"; status: "Home 5G"; active: true; onToggled: toggleWifi(); onDrilldown: open("wifi") }
    UiTile { width: (parent.width - 6) / 2; theme: theme; icon: "bluetooth"; title: "Bluetooth"; status: "Off" } }
```
