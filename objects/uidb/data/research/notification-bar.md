# Research: notification bars (a blocked pop-up, a crashed add-on), where they sit.

## Round 1 (2026-12-27): strip or floating card

The bars stay Firefox's own (`notification-message`): when they show, their text and buttons are upstream. Their look is the entry `info-bar`; only the place was open. Firefox keeps their toolbar in the toolbox, which here is the address bar card: with the restyle they were off screen, below the pill.

No web round: the content is Firefox's and the question is only the place.

Candidates, captured with a warning and two buttons, in dark and light:
- A, a strip above the page block, which moves down (the entry's place).
- B, a card at the top centre of the page, over it.
- C, the card of B at the bottom, above the pill.

Not verified:
- Real notifications (only a sample one), several at once, a long message, a narrow window.
- The browser has no warning colour: the icon is `accent`, `danger` for a critical one.

Decision (2026-12-27): B. What it costs: the card covers the top of the page until answered or closed.
