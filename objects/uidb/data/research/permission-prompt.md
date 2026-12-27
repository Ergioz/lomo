# Research: permission prompts and the other doorhangers (location, saving a password), where they sit.

## Round 1 (2026-12-27): against the address bar, at the top or in the centre

The panel stays Firefox's own (`#notification-popup`): when it asks, its text, fields, buttons and access keys are upstream. It takes the card of the other popovers, the fields of `text-field`, the box of `checkbox` and the buttons of `button`. Firefox anchors it to an icon of the address field: with the restyle it opened below the pill, off screen.

No web round: the content is Firefox's and the question is only the place.

Candidates, captured with a location request and a password save, in dark and light:
- A, against the address bar card: above the pill, below the bar in the sidebar.
- B, the top centre of the page, where the notification bars are.
- C, the centre of the page.

A was recommended: a request is about the site whose address is shown, and a page can draw a box of its own at its top or centre more easily than one touching the browser's bar.

Not verified:
- A real request from a site, several requests at once, the add-on install prompt, the site identity and tracking panels (other panels, still Firefox's).

Decision (2026-12-27): A.
