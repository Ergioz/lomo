# The queue of the UI database: elements found while auditing apps that have no entry yet.

One line each: `- **name** (where it was found): what is open`. A line leaves this file when it becomes a prototype.

- **spacing roles (inset, squish, stack, inline)** (spacing research round 3): the roles on top of the list of allowed distances.
- **squish paddings** (spacing roles): paddings of buttons and rows (more horizontal than vertical) are not measured or decided.
- **hand checks on the laptop** (`lomo uidb window open`): the 10px switch glyphs and the 0.98 pressed scale at scale 1.25, the wheel on a scrolling tab strip. No prototype; the user looks and says what is wrong.
- **tooltip for a bare glyph** (entry `list-row`, drillable): the chevron's tooltip `Details` with `↵` is proposed by the entry, not yet looked at on the real screen at scale 1.25.
- **menus, round 2: behaviour** (was in the gallery's Open issues page): round 1 picked grouped rows (icon wells, keycaps, captions), accent hover, a soft danger row at the bottom, flat. Open: keyboard, submenu delay, mnemonics, motion, a menu that opens from a button. The mock is `objects/uigallery/qml/UiKitMenuMock.qml` in git at `eac3af1`.
- **LibreWolf, layout C: where the buttons go** (was in Open issues): downloads, extensions and menu always in the rail; back, forward, reload, URL and bookmark star on demand from the top edge or Ctrl+L; sidebar with Tabs and Bookmarks views. The mock is `objects/uigallery/qml/UiKitBrowserMock.qml` in git at `eac3af1`.
- **icon style outside the notch** (entry `icon-style`): the `Lomo-Material` theme and Obsidian; whether a selected state gets a filled form.
- **other apps** (radius, spacing, size scale, switch, tab, scrollbar): Obsidian, Thunar and LibreWolf still use their own values; left aside on 2026-12-27 (notch first).
- **interaction states, icon bar segments** (entry `interaction-states`): hover and focus are a tone only; light palettes and other themes not measured.
