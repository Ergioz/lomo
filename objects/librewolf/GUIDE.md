# LibreWolf: how to drive it and where to touch it

How an agent inspects, styles and checks LibreWolf without touching the user's profile, and the map of the browser's structure. Findings are for LibreWolf 161.0 (nixpkgs pin of this flake); anything marked **open** was not settled in phase 1. The restyle is planned in `.scratch/librewolf/`.

## The loop

Through the dispatcher (the `librewolf` object, `objects/librewolf/README.md`): `lomo librewolf loop` (start the sandbox if needed, run the chrome checks), `see <out.png> [selector]`, `popup <out.png> [js]` (real window; the `screen` hazard returns your screen even on failure), `check` (the smoke run, cached), `start` / `stop`. They wrap `lomo-fox`, described below.

`objects/librewolf/sh/lomo-fox` (also on PATH as `lomo-fox`; engine `py/lomo-fox.py`, Marionette in the privileged *chrome* context) drives a headless LibreWolf with a **fresh profile** in `$XDG_RUNTIME_DIR/lomo-fox`, the prefs the module declares (read from the flake, so the layout is the user's: vertical tabs on the right) and Marionette on port 2859. It never opens the real profile and never needs a display.

```
lomo-fox start [--full] [--chrome DIR] [--legacy] [--window] [--mode dark|light] [--palette NAME] [--size WxH]   # ~8 s; --full = with the policy extensions (needs network); --window = a real window, see below
lomo-fox dom "#nav-bar" 3          # geometry tree of what is visible
lomo-fox style "#nav-bar" background-color border-radius
lomo-fox css file.css... | css reload     # try a sheet without the profile dir
lomo-fox snap out.png [selector]          # whole window or one element, then Read the PNG
lomo-fox grab out.png                     # with start --window: grim of the output, popups included
lomo-fox open about:preferences           # navigate (content context)
lomo-fox hover "#sidebar-container"       # pointer onto an element or x y (hover states; the sidebar rail opens)
lomo-fox click 600 300 [right]            # a real pointer click at window coordinates; right opens the page context menu (needs --window to see it)
lomo-fox eval '<chrome js>' | eval --content '<page js>'   # a body with `return`; `await` works
lomo-fox selectors file.css               # selectors that match nothing in the chrome
lomo-fox check checks.json                # assertions, exit 1 on failure
lomo-fox stop
```

`objects/librewolf/sh/smoke` starts it, runs `objects/librewolf/data/chrome-checks.json` and proves a broken selector fails; the gate runs it whenever `lomo-fox`, the checks, `objects/librewolf/` files change. A check is `{name, sel, exists, visible, style:{prop:value}, rect:{x,y,width,height}}`.

Facts that decide how to work:

- **Marionette needs `MOZ_REMOTE_ALLOW_SYSTEM_ACCESS=1`** for the chrome context, and a visible "remote control" stripe appears in the URL bar (it is the automation marker, not a bug).
- **Headless screenshots render the whole window chrome** (tabs, sidebar, URL bar, page), not only the page. **Popups are not captured** (menus, panels, the URL dropdown, tooltips): they are separate widgets. You can still open them (`gURLBar.focus()`, a click on a rail button) and read their DOM, geometry and computed style. To *see* one, use a real window: `lomo-fox start --window` (below).
- **Real window for popups.** `lomo-fox start --window` starts the same throwaway browser (same profile, prefs, Live-Linked `chrome/`) without `MOZ_HEADLESS`, after moving **your screen to an empty Niri workspace** of the focused output (it fails if there is none); the window is a normal tiled one there. Open the popup with `lomo-fox eval` (or a click on the rail button), wait, then `lomo-fox grab out.png` (`grim` of the whole output, popups included, about 0.7 s after the call so the popup has animated in) and Read the PNG. `lomo-fox stop` kills the browser and **returns you to the workspace you were on**. Do the whole sequence in one command chain with `stop` last, so the screen is borrowed for seconds, not minutes. `PanelUI.show()` and similar calls from the engine do not open a panel whose toolbar button is hidden: click the rail button instead (it borrows the anchor). Output is the whole screen (the Niri bar and wallpaper are in it): crop mentally, or pass it through an image tool.
- **Popups without borrowing the screen.** Inside `lomo-headless` (`lomo-headless sh -c 'lomo-fox start --window && ... && lomo-fox stop'`) the real window lives in the throwaway compositor: `grab` captures popups, Niri is not asked, and `start` leaves fullscreen so the layout rules apply. `--chrome DIR` with a copy of the sheets renders a variant without touching the live browser.
- **How CSS reaches the browser (decided: AutoConfig hot reload).** `objects/librewolf/js/lomo-chrome.cfg` is an AutoConfig script baked into the package (`extraPrefsFiles`, `general.config.sandbox_enabled = false`). It polls `chrome/userChrome.css` and `chrome/userContent.css` in the profile every 400 ms and (re)registers them as user sheets with `nsIStyleSheetService`, so a saved edit repaints every open window in about a second, no restart. `objects/librewolf/nix/module.nix` links the files of `objects/librewolf/{css,js,data}/` into `~/.librewolf/default/chrome/` (Live Links with `my.session.liveReload`). Verified: the sheet present at startup applies, an edit repaints, restoring the file reverts (`librewolf-smoke` asserts all three). Limits:
  - It reaches the browser chrome and internal `about:` pages, **not websites.** Tried from the chrome and failed on duckduckgo.com: `USER_SHEET`, `AGENT_SHEET`, `AUTHOR_SHEET`, and a process script (`Services.ppmm.loadProcessScript`) registering the sheet in the content processes. What does reach websites is Firefox's own startup load: `userContent.css` plus `toolkit.legacyUserProfileCustomizations.stylesheets = true` (`lomo-fox start --legacy`), with `@-moz-document domain(...)` working, but only read at startup. **Open (level 07)**: a faster loop for site styles.
  - `lomo-fox css <file>` is a second, ad-hoc way to try a sheet without touching the profile directory.
- **Shadow DOM is the wall for CSS.** A selector cannot cross a shadow root. In chrome 161 the ones that matter: `sidebar-main` (the sidebar launcher: tool buttons, expand/collapse), every `moz-button` / `moz-button-group` / `moz-checkbox` / `moz-badge`, and `sidebar-opentabs-preview`. What passes: inherited custom properties (`--toolbar-bgcolor`, `--button-*`, `--in-content-*`), `::part(...)` where the component exposes one, and `appearance`. Anything else needs JS in the chrome (adopting a sheet into the shadow root).
- **JS in the chrome goes through AutoConfig** (a WebExtension cannot touch the browser chrome), so the engine above is also where shadow-DOM styling (adopting a sheet into a shadow root) and the edge-reveal bars of level 06 will live.
- `lomo-fox` runs the module's own package by default (the same 161.0 build plus `lomo-chrome.cfg`, ships uBlock Origin) and `--full` runs Home Manager's `finalPackage` (adds the policy extensions, whose welcome tabs open). It links the object's `css/`, `js/` and `data/` files as the profile's flat `chrome/`, so what you edit is what the sandbox hot-reloads. The package is rebuilt on every start (instant when nothing changed).

## Structure map (chrome, vertical-tabs layout)

IDs below are stable handles; `lomo-fox dom` prints the live tree.

| Area | Elements | Notes |
| --- | --- | --- |
| Window | `#main-window` (root), `#navigator-toolbox`, `#browser` | `#main-window` carries the theme variables; the rest is two rows: toolbox over `#browser`. |
| Toolbar | `#nav-bar` > `#nav-bar-customization-target`: `#back-button`, `#forward-button`, `#stop-reload-button`, `#urlbar-container` (`#urlbar` is a `moz-urlbar`, light DOM), springs, `#downloads-button`, `#fire-button`, `#unified-extensions-button`, extension actions, `#new-tab-button`, `#alltabs-button`, `#PanelUI-menu-button` | Toolbar order is a user pref (CustomizableUI), so assert on IDs, not on order. |
| Tabs (vertical) | `#vertical-tabs` > `#tabbrowser-tabs` > `#tabbrowser-arrowscrollbox` > `tab` | Layout comes from `sidebar.verticalTabs` + `sidebar.revamp`. `#TabsToolbar` exists but has zero size. Pinned tabs and tab groups add containers. |
| Sidebar | `#sidebar-container` > `sidebar-main` (shadow DOM) + `#sidebar-launcher-splitter`; the tab list lives in the same block | The launcher (expand, tools, history, bookmarks) is inside the shadow root. |
| Page | `#tabbrowser-tabbox` > `#tabbrowser-tabpanels` > `.browserSidebarContainer` > `browser` | The rounded "page block" of the kit is this element. Content is a separate process: only `userContent.css` styles inside it. |
| Popups | `#appMenu-popup`, `#unified-extensions-panel`, `#tabContextMenu`, `#contentAreaContextMenu`, `#PopupAutoComplete`, `#urlbar-results`, `#sidebar-tools-overflow`, ... | Built lazily on first open: query them after opening. Menus are `menupopup` (shadow DOM open), panels are `panel`. |
| Internal pages | `about:preferences`, `about:addons`, `about:newtab`, `about:downloads`, `about:config`, `about:privatebrowsing`, `about:neterror` | Styled by `userContent.css` and the `--in-content-*` variables. `about:preferences` and `about:addons` use `moz-*` components (shadow DOM). |
| Websites | `userContent.css`, `@-moz-document domain(...)` | DuckDuckGo is the first one (level 7). |

Where the source is (for reading, never for editing): `unzip` the `omni.ja` files of the package into a scratch directory, `lib/librewolf/browser/omni.ja` (the browser: `chrome/browser/content/browser/browser.xhtml`, `sidebar/sidebar-main.{mjs,css}`; skin `chrome/browser/skin/classic/browser/{browser.css,browser-shared.css,urlbar.css,sidebar.css,tabbrowser/,urlbar/}`) and `lib/librewolf/omni.ja` (toolkit: `chrome/toolkit/content/global/elements/` for the `moz-*` components, `chrome/toolkit/skin/classic/global/`). Find the package with `readlink -f $(which librewolf)`.

## What breaks on a browser update

A Firefox major version renames or restructures chrome elements, and `moz-*` components change their parts. The flake pins 161.0, so nothing moves until `nix flake update`. When it does, `librewolf-smoke` shows which IDs are gone (the checks) and `lomo-fox selectors <css>` lists every selector of a stylesheet that now matches nothing. Variables and IDs of the main chrome survive for years; sidebar, tabs and anything with `moz-*` change most.

## Not decided yet

- A faster loop for styling websites (level 07).

## The styling as built (level 01 done)

- **Tokens**: `lomo-ctl` Theme Target `targets/librewolf.rs` writes `chrome/lomo-colors.css` (the `--n-*` levels of both polarities, light on `:root` and dark under `prefers-color-scheme`, plus the `--n-text-*` / `--n-icon-*` sizes) whenever `theme apply` runs and `~/.librewolf/default` exists. `lomo-chrome.cfg` watches it too, so a palette change repaints the open browser. The sandbox runs the same `theme apply` into its own HOME (`lomo-fox start --palette scuro-1 --mode dark`; `--mode` also sets `ui.systemUsesDarkTheme`, which is what the system colour scheme does on the real machine).
- **Window**: `chrome/userChrome.css` makes the toolbox, toolbar, sidebar and `#browser` row one flat `--n-window` body (L0), maps Firefox's own `--toolbar-*` / `--lwt-*` variables onto the kit, removes the rules under the toolbox, and turns `#tabbrowser-tabpanels` into a 16px `--n-block` block inset 10px on every side (L1). A page paints its own background over the block: the block's tone only shows for transparent pages, its shape always.
- **Fullscreen**: `:root[inFullscreen]` drops the gap and the corner (checked by setting the attribute in the sandbox; a real DOM fullscreen needs a window, **open**).
- **Checks**: `chrome-checks.json` asserts the tokens loaded, the body tone, the 16px block and its inset, with `tokens: {prop: "--n-token"}` comparing a computed style with what the token resolves to.

## The rail's action groups and the address bar

- **Bar**: `#navigator-toolbox` is one card that is always on screen (research `address-bar-notch.md`). Sidebar closed: a 300 wide pill at the bottom centre of the page with only the address; whole (600) under the pointer, with the focus in it, or while `lomo-menu-open` is set; it rides above the find bar. Sidebar open: the top section of the sidebar, two rows (sidebar button, back, forward, reload; the field). Both are written as `top` / `left` so the move animates, and no `transform` is used: a lent anchor button is `position: fixed` inside it. Do not give `#nav-bar-customization-target` `display: contents`: Firefox opens the downloads panel only if the button's parent is visible. Suggestions open upwards from the pill, downwards in the sidebar.
- **Block hierarchy**: the window is L0; the page and the rail are sibling L1 blocks with one gap. The rail opens *beside* the page and narrows it: Firefox takes the opened rail out of the flow, so `#tabbrowser-tabbox` gets a `margin-inline-end` of the rail width plus a gap (needs `!important`: Firefox's own rule wins over a user sheet). `--lomo-rail-w` (65px, 320px open) and `--lomo-page-w` drive both the page and the bar.
- **Rail groups** are built by `chrome/rail.js` into the shadow DOM of `sidebar-main` (a selector cannot get in there, so the styles are `chrome/shadow.css`, adopted into that shadow root by the same script). Order top to bottom: the tab list, new tab / new window / private window, a flexible gap, one bar with up to three configurable slots (today only the menu) then three fixed essentials (settings, extensions, downloads). Opened, the tab list and the labelled page actions are one section over the whole height and the bar is an icon bar. Closed, the sidebar is not on screen: the button at the start of the address bar or `Ctrl+Alt+Z` opens it; opened, the same button (in the bar, now on top of the sidebar) closes it.
- **Slots** come from `chrome/rail-actions.json` (`{"slots": [...]}`). The catalogue and each action's command are in `rail.js`; the engine (`lomo-chrome.cfg`) re-runs `rail.js` when any of `rail.js`, `rail-actions.json`, `shadow.css` changes and for every window that opens. Unknown or repeated ids are dropped and more than 3 are refused, each shown as a warning button whose tooltip says why (never silently). A JSON syntax error gives the same warning and no slots.
- **Download card**: `rail.js` adds `#lomo-download` to every window (styled in `userChrome.css`), fed by `Downloads.getList`; one progress card while something downloads, one card per finished or failed download until closed (research `download-indicator.md`).
- **Main menu**: the rail's Menu button opens our own list (`menus.js`, `lomoMenus.appMenu(button)`; entry `menu`), not Firefox's `appMenu`: a row added upstream does not show up by itself. A button's menu is opened with `openPopup(button, ...)`: a `moveTo` after showing is not always honoured.
- **Anchors**: Firefox opens the menu (fallback only), extensions and downloads panels from toolbar buttons that the layout hides, and a `display: none` anchor opens nothing. `rail.js` borrows the old button for one click: it sets `lomo-anchor` (the stylesheet lifts its hide rule for that attribute; inline styles cannot beat a user-sheet `!important`) and puts it under the clicked rail button, then restores it on `popuphidden`.
- **Search engine picker**: Firefox's panel; `userChrome.css` draws the card, `menus.js` styles the `panel-item` shadow roots and, on the list's `showing` event (`popupshowing` is too late), wraps `openPopup` to anchor it to the address bar card.
- **Find bar**: CSS only (a fixed card anchored to the page, `userChrome.css`); `menus.js` gives its checkboxes their tooltips on `findbaropen`.
- **Notification bars**: `menus.js` moves `#notifications-toolbar` out of the toolbox (which is the address bar card) and styles the `notification-message` shadow roots. Never force a margin on a message: Firefox closes it by animating `margin-top` and waits for the end.
- **Panels on the bar** (permission prompts, the star's bookmark panel): `userChrome.css` draws them, `menus.js` wraps their `openPopup` to hang them from the address bar card; the star's anchor (`BookmarkingUI.anchor`) is replaced too, Firefox throws when no icon of the field is visible.
- **Evaluating `rail.js`**: it is one function expression run in a system-principal sandbox (`Cu.evalInSandbox`), because `new Function` is blocked by the chrome CSP; `loadSubScript` refuses `file:` URIs from the Marionette context and the engine reads the file itself.
- **Checks**: `chrome-checks.json` accepts `"sel": "host >>> inner"` to look inside a shadow root and `children` to count; `librewolf-smoke` builds a rail from a temporary config, edits it, and demands the warning for a fourth slot.
