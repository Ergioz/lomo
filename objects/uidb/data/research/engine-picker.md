# Research: the search engine picker in the address field, how the engines and the places to search in are laid out.

## Round 1 (2026-12-27): rows, tiles or an icon bar

The panel stays Firefox's own (`.searchmode-switcher-panel`): which rows it holds and what a click does are upstream. It takes the card, captions and wells of the entry `menu`, sits 6 from the address bar card (above the pill, below the bar and as wide as it in the sidebar), and heads its two groups "Search with" and "Search in" with no lines.

No web round: the content is Firefox's and the question is only its layout.

Candidates, captured from the pill and from the sidebar, in dark and light:
- A, one row per engine, then the places as rows.
- B, two grids of four tiles: shorter and wider, "DuckDuckGo No-AI" takes two lines.
- C, the engines in an icon bar over the rows: engines are told apart by their icon alone.

Not verified:
- The real engines and their icons (the sandbox loads none; four were injected).
- A click of the mouse on the magnifier: in the sandbox the panel opens and closes at once, with and without our sheets.

Decision (2026-12-27): A.

## Round 2 (2026-12-28): no picker

The user wants one engine, DuckDuckGo, no way to choose and no engine chip in the field: a search is typed and goes there. The panel of round 1 is removed with its code; the engines are limited by the `SearchEngines` policy.
