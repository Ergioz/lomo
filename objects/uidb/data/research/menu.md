# Research: a menu (context menu, app menu): how its current row looks, then its other parts.

## Round 1 (2026-12-27): the current row

The accent tint for hover and keys (chosen 2026-12-20, `.scratch/librewolf/map.md`, "Menus") is older than the entry `interaction-states` (tone for the pointer, tone and 2px accent bar for the keys, no exception). Kept from that round: grouped rows, captions, icon wells, keycaps, the soft danger row, flat.

Applied first, from the database: card radius 12 and padding 6, rows 30 with radius 6, wells 22 with radius 4, icons 16, title 11px, disabled 0.5, the window's tone in light.

Candidates, captured on the tab menu in the sandbox:
- A, the database's rule.
- B, the accent tint of 2026-12-20, as an exception for menus.

Decision (2026-12-27): A.

No web round: the question was between two decisions already taken here.

## Round 2 (2026-12-27): how the groups are told apart

The entry `surfaces` says a section tells a group apart by its tone, with no line. It was written for a page card, not for a menu. Candidates, captured on the link menu: A, captions and lines (as built); B, one section per group, 6 apart, rows with radius 4; C, captions and 12 of space, no lines.

Decision (2026-12-27): C. Entry `menu` written (draft).

## Round 3 (2026-12-27): what the app menu holds

Candidates, captured in the sandbox in dark and light: A, every row of Firefox's menu; B, without what the sidebar already has; C, the frequent rows and the rest under More; then the user's mix of B and C: D1, only the sidebar's duplicates under More (More Tools and Help stay outside); D2, those and More Tools and Help under More.

Decision (2026-12-27): D2. In D1 "More" sat on top of "More Tools" and the two could not be told apart.

The rows are our own list (`menus.js`), not a copy of Firefox's `appMenu`; the submenus History, Bookmarks and Tab groups show a first, plain content (10 recent items and a manage row) that is not judged yet.

## Round 4 (2026-12-27): the zoom row

Candidates, captured in the main menu in dark and light: A, four bare cells (out, level, in, full screen), as first built; B, the database's `time-stepper` (two filled buttons around "Zoom 100%") with full screen beside; C, two ordinary rows: "Zoom" with a compact strip at its end, then "Full Screen" with its key.

Decision (2026-12-27): C.

## Round 5 (2026-12-27): how submenus open

Candidates, captured with More open in dark and light: A, a second card beside the menu (as built); B, the same card, with a back row; C, an accordion under the parent row. A submenu never opens on hover (decided 2026-12-20).

Decision (2026-12-27): B. It applies to the context menus too.

## Round 6 (2026-12-27): what the History submenu shows

Candidates, captured with sample pages in dark and light: A, Reopen Closed Tab and Manage History, then 10 recent pages with one glyph (as first built); B, 10 recent pages with their site icons, the two actions at the foot; C, by time: the last closed tabs by name, today, yesterday, Manage History.

Decision (2026-12-27): C. Site icons for page rows.

## Round 7 (2026-12-27): what the Bookmarks submenu shows

Candidates, captured with sample bookmarks in dark and light, all with site icons: A, the two actions then 10 recent; B, as filed (toolbar, then the rest, folders drill down), actions at the foot; C, 4 recent, then folders, then actions.

Decision (2026-12-27): B.

## Round 8 (2026-12-27): what the Tab groups submenu shows

Candidates, captured with sample groups in dark and light: A, one glyph for all, open and saved told apart by glyph and caption; B, a dot of the group's colour (hollow when saved) and the number of tabs; C, the same dot, each group opening its tabs in the card.

Decision (2026-12-27): B.

## Round 9 (2026-12-27): the long menu

Candidates, captured half-way down 40 bookmarks in dark and light: A, fades with chevrons (as built on 2026-12-20); B, the database's `scrollbar` thumb alone; C, the fades without chevrons and the thumb.

Decision (2026-12-27): C, with the submenu's back row pinned.

## Round 10 (2026-12-27): back, forward, reload, bookmark

Candidates, captured on the page menu in dark and light: A, four bare icons (as built on 2026-12-20); B, the database's `icon-bar`; C, four ordinary rows with names and keys.

Decision (2026-12-27): B.

## Round 11 (2026-12-27): how the address field's menu is laid out

The menu is Firefox's `#textbox-contextmenu`: Undo, Redo, Cut, Copy, Copy Clean Link, Paste, Paste and Go, Delete, Select All. Its style is this entry's; the question is the layout.

What the web says:
- Fluent's text controls open a command bar flyout; its guidance puts common commands (Cut, Copy, Paste, Delete) among the primary ones, shown as icons.
- Apple: a context menu hides unavailable actions, with Cut, Copy and Paste as the exception that may stay dimmed.

Candidates, captured in the sandbox in dark and light:
- A, Firefox's order under one caption, EDIT. Familiar positions; the longest run of equal rows (319 high).
- B, Fluent's split: Cut, Copy, Paste, Delete in the `icon-bar` (as back and forward in the page menu), then Paste and Go and Copy Clean Link, then Undo, Redo, Select All (234 high). The four actions lose their names.
- C, by what they act on: ADDRESS (Paste and Go, Copy Clean Link), then EDIT (347 high).

Not verified:
- The default order and the primary set of Fluent's text flyout (only the general guidance came up).
- Apple's rule comes from a search excerpt of the context menu page; the page was not read.
- No source for the order of Chrome's or Firefox's address field menu; the rows come from our sandbox.

Decision (2026-12-27): B. What it costs: Cut, Copy, Paste and Delete have no name on screen (it is in the tooltip).

Sources:
- https://learn.microsoft.com/windows/apps/design/controls/command-bar-flyout
- https://developer.apple.com/design/human-interface-guidelines/context-menus

## Round 12 (2026-12-27): what the bookmarks context menu holds

A right click on a row of the sidebar's bookmarks tree does nothing of ours today. Firefox's catalogue for a bookmark is `#placesContext` (the library window's). New Separator is left out: the tree does not draw separators.

What the web says (Apple, context menus): a small set of quick actions, about three groups at most; a submenu needs a title that says what is in it.

Candidates, captured on a bookmark and on a folder, in dark and light:
- A, all of Firefox's rows that apply, in groups. Page: Open (4) and Open in Container Tab; Edit, Cut, Copy, Paste; New Bookmark, New Folder; Manage; Delete. Folder: Open All in Tabs; Edit, Cut, Copy, Paste, Sort by Name; the new rows; Manage; Delete.
- B, short. Page: New Tab, New Window, Private Window; Edit, Copy Link; Delete. Folder: Open All in Tabs; New Bookmark, New Folder; Edit; Delete. Cut, Paste, Sort and Manage are not reachable from the tree.
- C, B with a More submenu holding the rest of A (as in the app menu, round 3).

Not verified:
- The rows of Chrome's bookmark menu (only extensions came up).
- Apple's numbers come from a search excerpt; the page was not read.
- No source on whether a tree in a sidebar should differ from a library window.

Decision (2026-12-27): C. What it costs: Cut, Paste, Sort and Manage are one step deeper.

Sources:
- https://developer.apple.com/design/human-interface-guidelines/context-menus
