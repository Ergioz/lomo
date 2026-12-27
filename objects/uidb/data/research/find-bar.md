# Research: the find bar (Ctrl+F), where it sits and how its options are said.

## Round 1 (2026-12-27): strip or card

The bar stays Firefox's own (`findbar`): the search, its options and the quick find are upstream. It takes the field of the entry `text-field`, the buttons of `icon-button` and, as a card, radius 12 and padding 6.

No web round: the content is Firefox's and the question is only its place and look.

Candidates, captured on a page with matches, in dark and light:
- A, Firefox's place: a strip at the bottom of the page, the four options as checkboxes with their names; the pill rides above it.
- B, a card at the top right of the page, the options as on and off icon buttons.
- C, the card of B at the bottom centre, in the pill's place; the pill hides while the bar is open (sidebar closed).

Not verified:
- The quick find (`/`), a phrase not found, a narrow window, real keyboard travel over the buttons.

Decision (2026-12-27): C. What it costs: the options' names are only in their tooltips, and the address is not shown while searching.
