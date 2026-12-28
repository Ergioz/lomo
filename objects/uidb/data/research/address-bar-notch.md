# Research: the browser's address bar as a notch that stays visible (LibreWolf).

## Round 1 (2026-12-27): its shape and what it covers

Asked by the user: the bar always on screen, as a notch, instead of hidden until the top edge or Ctrl+L. The bookmarks bar under it is removed (`#PersonalToolbar`, decided the same day).

Candidates, captured over a real page in dark and light, the notch in the window frame's tone with two concave corners:
- A, the whole bar (back, forward, reload, field, star, sidebar button) hanging from the top edge, over the page.
- B, at rest only the address, 26 high and about 340 wide; the whole bar with the pointer or the field. It covers much less.
- C, the page starts under the bar: nothing is covered, about 54 of height is lost on the whole width, and it reads as a toolbar.

No web round: the reference is the desktop shell's own notch.

Not verified:
- The suggestions dropdown, the engine picker and the field's menu under a notch.
- A page with its own fixed header under the notch, beyond this one.

Decision (2026-12-27): the behaviour of B (small at rest, whole when used). Its place is open: the user does not want to see two notches on the screen.

## Round 2 (2026-12-27): where the bar sits, so it does not read as a second notch

Candidates, all behaving as B, captured on the whole window in dark and light:
- D, a floating pill at the bottom centre of the page: nothing in common with the desktop's notch.
- E, a tab of the window frame in the top left corner, with two concave corners.
- F, the same tab in the bottom left corner.

Decision (2026-12-27): D. Then, from the user: with the sidebar open the bar moves into it, animated; the sidebar may be wider.

Not verified: in D and F the suggestions, the engine picker and the field's menu have to open upwards; the download cards share the bottom edge (right side).

## Round 3 (2026-12-27): where the bar sits inside the open sidebar

The sidebar widened from 249 to 320; the bar takes two rows there (back, forward, reload over the field). Candidates, captured in dark and light: G, it stays on the page as D; H, at the top of the sidebar, over Tabs / Bookmarks; I, at the bottom, over the icon bar.

Not verified: the animation; how the forced widths (`.wrapper`, tab list) behave with the splitter.

Decision (2026-12-27): H, and the button that closes the sidebar sits in the bar's row of buttons, not beside Tabs / Bookmarks. Built the same day with D. What it costs: the pill covers the bottom centre of the page; the sidebar takes 71 more of the page's width. Then: the sidebar button goes to the left, in the pill as in the sidebar.

## Fullscreen (2026-12-28)

The bar's rules stopped at fullscreen (F11, and the compositor's): Firefox's own top bar came back. Candidates: A, laid out as any window; B, the page to the edges with no pill at rest, the pointer or `Ctrl+L` brings the bar; C, the fixed top bar.

Decision (2026-12-28): B. With the sidebar open the window keeps its usual layout.
