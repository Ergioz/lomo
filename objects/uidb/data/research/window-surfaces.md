# Research: the colour levels of an app window (LibreWolf first): window body, blocks, sections, current item.

## Round 1 (2026-12-27): which tones

Question: entry `surfaces` is written for a notch panel. What tones does an app window take?

Sources:
- Windows 11 has two layers: a base (menus, commands, navigation) and a content layer, one piece or split into cards. The page gives no tones.
- libadwaita names window, view, sidebar, headerbar, card and popover backgrounds. In dark the view is darker (#1d1d20) than the window (#222226) and the sidebar lighter (#2e2e32); in light the view is white, the window #fafafb, the sidebar #ebebed.
- Earlier research `containers.md`, rounds 1 and 7: recessed sections on a card, chosen for the panels.

Candidates, captured on the real browser (sandbox, palette scuro-1), with the decided radius, spacing, size and icon measures:
- A, the notch's surfaces: body `bg` (black in dark), rail and bar `softCard`, sections `sectionFill`, current `sectionCurrent`. One look for shell and apps; the window no longer matches the terminal's tone.
- B, the same structure on the terminal's tone: body = the window tone of today, blocks one step up, sections back to the body tone, current one step more. Apps match the terminal; two sets of values to keep.
- C, today: `--n-window`, `--n-block`, `--n-card`, `--n-well`, no sections for the tabs, old measures.

Not verified: other palettes; the floating bar over a white page in light (its card is white on white in A and B); contrast numbers (`lomo uidb contrast` after the choice).

## Round 2 (2026-12-27): decision, B (the terminal's tone)

The user chose B. Cost: two sets of values, the shell's and the apps'.

## Sources

- https://learn.microsoft.com/en-us/windows/apps/design/signature-experiences/layering
- https://gnome.pages.gitlab.gnome.org/libadwaita/doc/1.7/css-variables.html
