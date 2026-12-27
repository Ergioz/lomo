---
id = "menu"
name = "Menu"
tier = "containers"
status = "draft"
tokens = ["radius.12", "space.6", "size.medium"]
component = "UiMenu"
specimen = "Menus"
grounds = ["softCard"]
---
# Menu: the context menu and the app menu, a flat card of 30 rows with icon wells and key caps, groups told apart by a caption and space (chosen 2026-12-27, research menu.md).

A list of commands that floats over the content, opened by a right click or a button. Draft: every part has been decided by the user; the component still lacks some (Drift).

## Follows
- Radius: card 12, padding 6, rows 6. Size scale: rows 30. List row: well 22 at x = 4, icon 16, title 11px medium at x = 34.
- Interaction states: the pointer gives a tone only, the keys add the 2px accent bar; disabled 0.5.
- Tooltip: the key cap (16 high, radius 4, 9px bold).

## Imposes
- Flat: no shadow and no outline. In an app window in light the card takes the window's tone (entry `surfaces`).
- Groups: a caption (9px bold, `fgMuted`) where the group has one, 12 of space between groups, no line and no section (2026-12-27, option C of the captures).
- The current row is `softHover`, never an accent tint (2026-12-27, option A, over the tint of 2026-12-20).
- A destructive command is a soft `danger` row at the bottom.
- Back, forward, reload, bookmark (2026-12-27, option B): the `icon-bar` as it is (track 38, segments 32, icons 20); Left and Right move in it, Up and Down leave it. A command that cannot run is 0.5.
- The address field's menu (2026-12-27, option B): Cut, Copy, Paste, Delete in the `icon-bar`; then Paste and Go, Copy Clean Link; then EDIT: Undo, Redo, Select All. A row Firefox adds only sometimes (add a search engine, forget an autofilled address) goes last.
- A bookmark's menu (2026-12-27, option C): OPEN in a new tab, window, private window; EDIT: Edit Bookmark, Copy Link; then More and the danger Delete. A folder's: Open All in Tabs; NEW: bookmark, folder; EDIT: Edit Folder; More, Delete. More holds the rest of Firefox's commands. A root folder has no Edit and no Delete.
- A long menu (2026-12-27, option C): the card stops at the window's height and scrolls; a 32 fade of the card's tone, out to the edge, on each edge with more rows (no chevron) and the `scrollbar` thumb; a submenu's back row stays pinned at the top.
- A row for a page carries the site's icon in the well, not a glyph.
- The History submenu (2026-12-27, option C): CLOSED TABS (3, a click reopens), TODAY (4), YESTERDAY (3), then Manage History; EARLIER only when the last two days are empty.
- The Bookmarks submenu (2026-12-27, option B): as filed, TOOLBAR then OTHER (the unsorted ones and, if not empty, the Bookmarks Menu folder), a folder opening in the same card; Bookmark This Page and Manage Bookmarks at the foot.
- The Tab groups submenu (2026-12-27, option B): OPEN then SAVED, each with a dot of the group's colour in the well (10, hollow when saved) and the number of tabs as a key cap.
- A value set in steps inside a menu (zoom, 2026-12-27, option C): an ordinary row with well and title, and at its end a strip 22 high (radius 4) of minus, value and plus; pressing the value resets it, the menu stays open. The pointer and the keys mark one button of the strip, not the row; Left and Right move in the strip, Up and Down leave it.
- A submenu opens on click or Right, never on hover, in the same card (2026-12-27, option B): its rows replace the menu's under a back row (arrow well, the submenu's name in bold); the back row or Left returns, Esc closes the menu. The card keeps its width and stays against its button.
- The app menu (2026-12-27, option D2): LIBRARY (History, Bookmarks, Tab groups, Passwords), PAGE (Find, Print, Save, Zoom, Full Screen), BROWSER (More), then Quit as the danger row. What the sidebar already holds sits under More: new tab and windows, Downloads, Extensions, Settings, More Tools, Help.

## Drift
- The browser's page, tab, address field, bookmark and main menus follow it (`objects/librewolf/js/menus.js`, `menus.css`); every other `menupopup` there is still Firefox's.
- The search engine picker is Firefox's own panel drawn after it (research `engine-picker.md`): card, captions, wells and rows.
- The component has no submenu, no value strip, no long menu and no icon bar.

## Snippet
```qml
UiMenu { theme: theme; rows: [ { caption: "LINK" }, { icon: "tab", title: "Open Link in New Tab" }, { gap: true }, { icon: "close", title: "Close Tab", danger: true } ] }
```
