# Research: the vertical tab list of the browser: how the selected tab is told from the others and from the one under the pointer.

## Round 1 (2026-12-27): the selected tab

Sources: a selected state needs a cue that is not colour alone (WCAG 1.4.1; Chrome's tab guidance asks for a shape, and warns that forced colours drop background fills). No source found that ranks a check against a fill for vertical tabs.

Candidates, captured on the real browser with everything else from the entries (rows 30, well 22, radius 4 in a section, hover = current tone):
- A, the chosen row of a choose-one list (entry `list-row`): accent icon in a tinted well, semibold title, check at the right, no fill.
- B, A without the check: quieter; in light the tinted well is weak.
- C, a resting fill, tinted well and semibold: the strongest at a glance; selected and hovered share the fill.

Not verified: forced colours; other palettes; the close button beside the check while hovered.

## Round 2 (2026-12-27): decision, A (the chosen row)

The user chose A: a selected tab is the chosen row of a choose-one list. Entry `list-row` updated.

## Round 3 (2026-12-27): the Tabs / Bookmarks switch, A (folder tabs)

The user chose folder tabs over a segmented control (which `segmented-control` rules out for swapping the whole content) and over the icon bar of before. Nothing new in the database: it is entry `tab`.

## Round 4 (2026-12-27): the close button, A (on the row under the pointer only)

Chosen over always visible and over selected plus hovered. Recorded as an exception in entry `tab`.

## Round 5 (2026-12-27): the bottom bar, C (four icons)

Candidates, captured opened in dark and light: A, six equal icons (menu, screenshot, mute, settings, extensions, downloads); B, two trios 12 apart; C, four in equal parts: screenshot and mute leave (they stay in the page and tab menus).

Decision (2026-12-27): C. Only `menu` stays in `rail-actions.json`; the three slots remain possible.

## Round 6 (2026-12-27): the tab list and the page actions, B (two sections)

Candidates, captured opened with six tabs in dark and light: A, one section with 12 of space (as built); B, two sections 6 apart; C, one section with a "NEW" caption.

Decision (2026-12-27): B.

## Sources

- https://developer.chrome.com/docs/modern-web-guidance/guides/ui-components/tabs
- https://w3c.github.io/wcag/techniques/general/G128

## Later (2026-12-27)

The expander left the row of the views: the address bar, on top of the sidebar, carries the button (research `address-bar-notch.md`). The sidebar is 320 wide.
