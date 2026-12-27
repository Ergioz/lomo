# Research: the browser's floating address bar with its suggestions: one card that grows, or two cards.

## Round 1 (2026-12-27): the shape when open

Decided parts, applied first: card radius 16 and padding 8; field 38 with the accent line and no ring (`text-field`); buttons 30; results as `list-row` rows in a section (`surfaces`), the keys with the 2px bar. Firefox 161 draws the view as a popover, so it can be anchored to the bar card.

Candidates, captured in the sandbox:
- A, one card that grows (entry `surfaces`: one card per page, content in sections).
- B, two cards 6 apart: the bar stays as it is and the results open below.
- C, before this step: Firefox's field spilling out of the card, two-line rows of 90.

Decision (2026-12-27): the user chose A.

No web round: this is the database's own surface rule against splitting it.

Not verified: long result lists, search-engine rows, tips, the narrow window; the bar over a white page in light.

## Round 2 (2026-12-27): the bar over a white page, light only

The white card is lost on a white page. No outline and no shadow (the surfaces are flat), so only the tone can move. Candidates: A, the card takes the window body tone, field and section window + 55% white; B, the card takes window + 55% white, field and section white; C, white as it is. The user chose A.
