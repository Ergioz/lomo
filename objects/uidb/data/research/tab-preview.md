# Research: the card shown on hovering a tab in the sidebar, its content and order.

## Round 1 (2026-12-27): title and picture

The panel stays Firefox's own (`#tab-preview-panel`): when it opens, what it holds and the thumbnail are upstream. Only CSS changes: the card follows the entry `menu` (radius 12, padding 6, picture radius 6), 268 wide, moved 12 off the tab so it clears the sidebar.

No web round: the content is Firefox's and the question is only its order and whether the picture shows.

Candidates, captured on a loaded page in dark and light:
- A, Firefox's order: title and site, then the picture.
- B, the picture first, then title and site.
- C, title and site only: 55 high against 191. The tab list already shows the title; C adds the site and the whole title.

Not verified:
- A very long title, a tab in a container, a tab not yet loaded (no picture), the tab group preview.

Decision (2026-12-27): A.
