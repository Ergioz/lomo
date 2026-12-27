# Research: the browser's extensions panel (a popover listing extensions), its layout.

## Round 1 (2026-12-27): how an extension is laid out

The panel stays Firefox's own (`#unified-extensions-panel`): click, each extension's menu and its warnings are upstream. Only CSS changes. Card, caption, wells and footer row follow the entry `menu`.

What the web says:
- Chrome's newer menu puts per-site access first; users in its feedback mostly want to list, pin and remove.
- Firefox's panel is a general list, with access controls in each extension's menu.

Candidates, captured with the real extensions in dark and light:
- A, rows of 30: icon well, name on one line, the "..." menu. The access text is not on screen.
- B, rows of 38: the name over Firefox's access text (9px, muted).
- C, tiles three in a row: icon over a short name. No "..." (right click only), names cut short, no room for a warning.

Not verified:
- The web round found nothing current about either menu's layout.
- A warning message under a row (blocklist, quarantine) was not produced in the sandbox.
- Hover text swap ("Open extension") and keyboard focus in the restyled rows.

Decision (2026-12-27): B. What it costs: the rows are 38 high and long names are cut with an ellipsis.

Sources:
- https://developer.chrome.com/blog/new-extensions-menu-testing
- https://groups.google.com/a/chromium.org/g/chromium-extensions/c/S0UhJoVKof0
- https://blog.mozilla.org/en/products/firefox/extensions-addons/heres-whats-going-on-in-the-world-of-extensions/
