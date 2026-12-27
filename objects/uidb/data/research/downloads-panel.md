# Research: the browser's downloads panel (a popover listing downloads), its layout.

## Round 1 (2026-12-27): how a download is laid out

The panel stays Firefox's own (`#downloadsPanel`): its rows, buttons, context menu and footer are upstream. Only CSS changes. Card, wells and footer row follow the entry `menu`; the download card at the page's bottom right (research `download-indicator.md`) hides while the panel is open, which in the unstyled panel showed from under it.

No web round: the content is Firefox's and the question is between layouts already decided for the extensions panel and the menus.

Candidates, captured with a running, a failed and two finished downloads, in dark and light:
- A, two lines per file as in the extensions panel: name over Firefox's details; the running one has the bar between them.
- B, A with captions IN PROGRESS and EARLIER.
- C, one line of 30 for an ended file (the details on hover), two only while running. A failure shows only as the retry button until hovered.

Not verified:
- A blocked or deleted file, a paused download, keyboard focus, the context menu.

Decision (2026-12-27): A.
