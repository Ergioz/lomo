# Research: Firefox's internal pages (`about:*`), what of the kit they take.

## Round 1 (2026-12-27): the size of the text

The pages stay Firefox's own. Tones and shapes are set on its design tokens: no violet, the tones of an app window (entry `surfaces`), radius 12 for cards and 6 for controls, buttons 30, the main button an accent label. The database has no page typography.

No web round: the question is a size on the user's own screen.

Candidates, captured on Settings and Add-ons, in dark and light: A, Firefox's 15px; B, the kit's 11px; C, 13px.

Decision (2026-12-27): C. Titles 16 and 20, secondary text 11.


## Round 2 (2026-12-27): the side navigation

Candidates, captured on Settings and Add-ons: A, rows 30 with an icon well, no fill at rest, a check on the current one, like the tab list; B, the same rows in one section; C, every row filled, the current one in accent.

Decision (2026-12-27): A.

## Round 3 (2026-12-27): the address pill over the foot of a page

Candidates, captured at the foot of Settings: A, as on websites, the pill floats over the page; B, the page column ends above the pill; C, no pill at rest, the pointer or `Ctrl+L` brings the bar.

Decision (2026-12-27): C. What it costs: the address is not on screen on these pages. New tab, home, the private window's page and error pages keep the pill.
