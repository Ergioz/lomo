// The sidebar rail's action groups, built into the shadow DOM of `sidebar-main` (hot-reloaded by `lomo-chrome.cfg`).
// It is one function expression `(function (win, cfg) { ... })`: `win` is a browser window, `cfg` is `{ slots, problems, css }` (the parsed
// `rail-actions.json` and the text of `shadow.css`). Running it again replaces what it built, so an edit of this file, of the
// json or of the css repaints every open window. Return `false` when the rail is not there yet (the caller retries).
(function (win, cfg) {
const doc = win.document;
const XHTML = "http://www.w3.org/1999/xhtml";
const sm = doc.querySelector("sidebar-main");
const root = sm && sm.shadowRoot;
const wrapper = root && root.querySelector(".wrapper");
if (!wrapper) return false;

// Firefox opens its panels from a toolbar button that the layout now hides, so a hidden button cannot anchor them. For the
// time of the call the old button is moved under the rail button that was clicked (invisible, not clickable), then put back
// once no panel is left open: a click in the extensions panel closes it and opens the extension's popup from the same button.
const anchored = (id, fn) => (w, btn) => {
  const a = w.document.getElementById(id);
  if (!a || !btn) return fn(w);
  const r = btn.getBoundingClientRect();
  const props = { position: "fixed", left: r.left + "px", top: r.top + "px", width: r.width + "px", height: r.height + "px", margin: "0", opacity: "0", "pointer-events": "none" };
  a.setAttribute("lomo-anchor", "");
  for (const [k, v] of Object.entries(props)) a.style.setProperty(k, v);
  w.lomoReturnAnchor?.();
  let timer = 0;
  const restore = () => {
    w.clearTimeout(timer);
    w.document.removeEventListener("popuphidden", later, true);
    a.removeAttribute("lomo-anchor");
    for (const k of Object.keys(props)) a.style.removeProperty(k);
    delete w.lomoReturnAnchor;
  };
  // The next popup may take a moment to load before it shows.
  const later = () => {
    w.clearTimeout(timer);
    timer = w.setTimeout(() => {
      if (![...w.document.querySelectorAll("panel")].some((p) => p.state !== "closed")) restore();
    }, 1500);
  };
  w.lomoReturnAnchor = restore;
  w.document.addEventListener("popuphidden", later, true);
  return fn(w);
};

// An extension pinned to the bar (uBlock pins itself) cannot be reached, its buttons are hidden there: it goes back to the panel.
const unpin = (w) => {
  for (const id of w.CustomizableUI.getWidgetIdsInArea("nav-bar")) {
    if (id.endsWith("-browser-action")) w.CustomizableUI.addWidgetToArea(id, "unified-extensions-area");
  }
};

// The catalogue: id, Material Symbols ligature, label, and what it does. The three groups are made from these ids.
const screenshots = () => ChromeUtils.importESModule("resource:///modules/ScreenshotsUtils.sys.mjs").ScreenshotsUtils;
const CATALOGUE = {
  "downloads": { icon: "download", label: "Downloads", run: anchored("downloads-button", (w) => w.DownloadsPanel.showPanel()) },
  "extensions": { icon: "extension", label: "Extensions", run: anchored("unified-extensions-button", (w) => { unpin(w); return w.gUnifiedExtensions.togglePanel(); }) },
  "settings": { icon: "settings", label: "Settings", run: (w) => w.openPreferences() },
  // Our own main menu (`menus.js`); Firefox's one where the running AutoConfig does not load that file yet.
  "menu": { icon: "menu", label: "Menu", run: (w, btn) => w.lomoMenus ? w.lomoMenus.appMenu(btn) : anchored("PanelUI-button", (x) => x.PanelUI.show())(w, btn) },
  "new-tab": { icon: "add", label: "New tab", run: (w) => w.BrowserCommands.openTab() },
  "new-window": { icon: "open_in_new", label: "New window", run: (w) => w.OpenBrowserWindow() },
  "private-window": { icon: "visibility_off", label: "New private window", run: (w) => w.OpenBrowserWindow({ private: true }) },
  "screenshot": { icon: "screenshot_region", label: "Screenshot", run: (w) => screenshots().notify(w, "Shortcut") },
  "mute-tab": { icon: "volume_off", label: "Mute or unmute the tab", run: (w) => w.gBrowser.selectedTab.toggleMuteAudio() },
  "pip": { icon: "picture_in_picture_alt", label: "Picture in picture", run: (w) => w.goDoCommand("View:PictureInPicture") },
  "find": { icon: "search", label: "Find in page", run: (w) => w.goDoCommand("cmd_find") },
  "print": { icon: "print", label: "Print", run: (w) => w.goDoCommand("cmd_print") },
  "reader-mode": { icon: "chrome_reader_mode", label: "Reader view", run: (w) => w.goDoCommand("View:ReaderView") },
  "devtools": { icon: "code", label: "Developer tools", run: (w) => w.document.getElementById("key_toggleToolbox").doCommand() },
  "passwords": { icon: "key", label: "Passwords", run: (w) => w.openTrustedLinkIn("about:logins", "tab") },
  "addons": { icon: "palette", label: "Add-ons and themes", run: (w) => w.BrowserAddonUI.openAddonsMgr() },
  "zoom": { icon: "zoom_in", label: "Reset zoom", run: (w) => w.FullZoom.reset() },
  "forget": { icon: "delete_sweep", label: "Clear recent history", run: (w) => w.goDoCommand("Tools:Sanitize") },
};
const WINDOWS = ["new-tab", "new-window", "private-window"];
const ESSENTIALS = ["settings", "extensions", "downloads"];

// The slots come from the config: unknown or repeated ids are dropped and more than MAX_SLOTS are refused, each as a problem
// that the group shows (a warning button) instead of failing silently.
const MAX_SLOTS = 3;
const problems = [...cfg.problems];
const slots = [];
for (const id of cfg.slots) {
  if (!CATALOGUE[id] || WINDOWS.includes(id) || ESSENTIALS.includes(id)) problems.push("unknown slot action: " + id);
  else if (slots.includes(id)) problems.push("repeated slot action: " + id);
  else slots.push(id);
}
if (slots.length > MAX_SLOTS) {
  problems.push("at most " + MAX_SLOTS + " slots, ignoring: " + slots.slice(MAX_SLOTS).join(", "));
  slots.length = MAX_SLOTS;
}

// Replace what an earlier run built, and the shadow stylesheet.
for (const el of root.querySelectorAll("[data-lomo]")) el.remove();
root.adoptedStyleSheets = root.adoptedStyleSheets.filter((s) => !s.lomo);
if (cfg.css) {
  const sheet = new win.CSSStyleSheet();
  sheet.replaceSync(cfg.css);
  sheet.lomo = true;
  root.adoptedStyleSheets = [...root.adoptedStyleSheets, sheet];
}

const button = (id, extra = {}) => {
  const def = CATALOGUE[id];
  const b = doc.createElementNS(XHTML, "button");
  b.className = "lomo-btn";
  b.title = def.label;
  b.setAttribute("aria-label", def.label);
  b.dataset.action = id;
  const glyph = doc.createElementNS(XHTML, "span");
  glyph.className = "lomo-glyph";
  glyph.textContent = def.icon;
  b.append(glyph);
  b.addEventListener("click", (event) => {
    try {
      def.run(win, b);
    } catch (e) {
      Cu.reportError("lomo-rail: " + id + ": " + e);
    }
    event.stopPropagation();
  });
  return b;
};

const group = (name, ids, problem) => {
  const g = doc.createElementNS(XHTML, "div");
  g.id = "lomo-rail-" + name;
  g.className = "lomo-group";
  g.dataset.lomo = name;
  for (const id of ids) g.append(button(id));
  if (problem) {
    // A bad config is shown, never swallowed: a warning button whose tooltip says what is wrong.
    const warn = doc.createElementNS(XHTML, "button");
    warn.className = "lomo-btn lomo-warn";
    warn.title = problem;
    const glyph = doc.createElementNS(XHTML, "span");
    glyph.className = "lomo-glyph";
    glyph.textContent = "error";
    warn.append(glyph);
    g.append(warn);
  }
  return g;
};

// The two views of the sidebar, one visible at a time, like the main tabs of a panel: "Tabs" (the tab list, the
// main view) and "Bookmarks" (the bookmarks tree, built below from `PlacesUtils`). The choice lives on the `sidebar-main` host as
// `lomo-view`, so a hot reload of this file keeps it; `shadow.css` shows the matching view.
const views = doc.createElementNS(XHTML, "div");
views.id = "lomo-rail-views";
views.className = "lomo-group lomo-views";
views.dataset.lomo = "views";
const setView = (name) => {
  sm.setAttribute("lomo-view", name);
  for (const b of views.querySelectorAll(".lomo-view")) b.toggleAttribute("active", b.dataset.view === name);
};
const viewButton = (name, icon, label) => {
  const b = doc.createElementNS(XHTML, "button");
  b.className = "lomo-btn lomo-view";
  b.title = label;
  b.setAttribute("aria-label", label);
  b.dataset.view = name;
  const glyph = doc.createElementNS(XHTML, "span");
  glyph.className = "lomo-glyph";
  glyph.textContent = icon;
  const text = doc.createElementNS(XHTML, "span");
  text.className = "lomo-view-label";
  text.textContent = label;
  b.append(glyph, text);
  b.addEventListener("click", (event) => {
    setView(name);
    event.stopPropagation();
  });
  return b;
};
// Closed, the sidebar is not on screen (`userChrome.css`). It opens and closes by a click or `Ctrl+Alt+Z`, never under the
// pointer: the button at the end of the address bar, and this one inside it (two glyphs, `shadow.css` shows the one that applies).
const toggle = () => {
  const state = win.SidebarController && win.SidebarController._state;
  if (state) state.launcherExpanded = !state.launcherExpanded;
};
const expander = doc.createElementNS(XHTML, "button");
expander.className = "lomo-btn lomo-expand";
expander.title = "Open or close the sidebar";
expander.setAttribute("aria-label", "Open or close the sidebar");
for (const [cls, name] of [["lomo-exp-open", "left_panel_open"], ["lomo-exp-close", "left_panel_close"]]) {
  const g = doc.createElementNS(XHTML, "span");
  g.className = "lomo-glyph " + cls;
  g.textContent = name;
  expander.append(g);
}
// A window starts with the rail collapsed (Firefox remembers the last state, and a fresh profile starts opened). A hot reload of
// this file in the same window leaves the state alone.
if (!win.lomoRailStarted) {
  win.lomoRailStarted = true;
  const s = win.SidebarController && win.SidebarController._state;
  if (s && s.launcherExpanded) s.launcherExpanded = false;
}
expander.addEventListener("click", (event) => {
  toggle();
  event.stopPropagation();
});

doc.getElementById("lomo-open")?.remove();
const open = doc.createElementNS(XHTML, "button");
open.id = "lomo-open";
open.title = "Open or close the sidebar (Ctrl+Alt+Z)";
open.setAttribute("aria-label", "Open or close the sidebar");
open.textContent = "left_panel_open";
open.addEventListener("click", toggle);
doc.getElementById("nav-bar").append(open);

// Downloads are said by cards at the bottom right of the page, whatever the sidebar does (styled by `userChrome.css`): one for
// what is running (file or count, percentage, bar), and above it one for each download that has finished (open the folder,
// close) or failed (retry, close), which stays until closed. A click on a card opens the downloads panel.
win.lomoDownloads?.();
doc.getElementById("lomo-download")?.remove();
{
  const { Downloads } = ChromeUtils.importESModule("resource://gre/modules/Downloads.sys.mjs");
  const { DownloadUtils } = ChromeUtils.importESModule("resource://gre/modules/DownloadUtils.sys.mjs");
  const { PrivateBrowsingUtils } = ChromeUtils.importESModule("resource://gre/modules/PrivateBrowsingUtils.sys.mjs");
  const stack = doc.createElementNS(XHTML, "div");
  stack.id = "lomo-download";
  stack.hidden = true;
  doc.documentElement.append(stack);

  const part = (cls, text, tag = "span") => {
    const e = doc.createElementNS(XHTML, tag);
    e.className = cls;
    if (text) e.textContent = text;
    return e;
  };
  const openPanel = anchored("downloads-button", (w) => w.DownloadsPanel.showPanel());
  const card = (state, icon, title) => {
    const c = part("lomo-dl lomo-dl-" + state, "", "div");
    c.tabIndex = 0;
    c.setAttribute("role", "button");
    c.append(part("lomo-dl-well", icon), part("lomo-dl-name", title));
    c.addEventListener("click", () => openPanel(win, c));
    c.addEventListener("keydown", (e) => { if (e.target === c && (e.key === "Enter" || e.key === " ")) { e.preventDefault(); openPanel(win, c); } });
    return c;
  };
  const action = (icon, label, run) => {
    const b = part("lomo-dl-act", icon, "button");
    b.title = label;
    b.setAttribute("aria-label", label);
    b.addEventListener("click", (e) => { e.stopPropagation(); run(); });
    return b;
  };
  const file = (d) => d.target.path.split("/").pop();

  const since = Date.now();
  const running = new Set();
  const ended = new Set(); // finished or failed while this window watched, oldest first
  const progress = card("running", "download", "");
  const percent = part("lomo-dl-percent"), bar = part("lomo-dl-bar"), fill = part("lomo-dl-fill");
  bar.append(fill);
  progress.append(percent, bar);

  const endedCard = (d) => {
    const failed = !d.succeeded;
    const c = card(failed ? "failed" : "done", failed ? "error" : "check", file(d));
    const size = d.totalBytes || d.currentBytes;
    const line = failed ? "Failed" : "Completed" + (size ? " \u00b7 " + DownloadUtils.convertByteUnits(size).join(" ") : "");
    const close = action("close", "Close", () => { ended.delete(d); show(); });
    const main = failed
      ? action("refresh", "Retry", () => d.start().catch(() => {}))
      : action("folder_open", "Open the folder", () => d.showContainingDirectory().catch((e) => Cu.reportError("lomo-chrome: rail.js: " + e)));
    const acts = part("lomo-dl-acts");
    acts.append(main, close);
    c.append(part("lomo-dl-line", line), acts);
    return c;
  };

  const tick = () => {
    const all = [...running];
    progress.querySelector(".lomo-dl-name").textContent = all.length > 1 ? all.length + " downloads" : file(all[0]);
    const known = all.every((d) => d.hasProgress && d.totalBytes);
    const done = known ? all.reduce((n, d) => n + d.currentBytes, 0) / all.reduce((n, d) => n + d.totalBytes, 0) : 0;
    percent.textContent = known ? Math.floor(done * 100) + "%" : "";
    fill.style.width = done * 100 + "%";
  };
  const show = () => {
    const cards = [...ended].slice(-3).map(endedCard);
    if (running.size) {
      tick();
      cards.push(progress);
    }
    stack.replaceChildren(...cards);
    stack.hidden = !cards.length;
  };
  // A progress tick only moves the bar: rebuilding the cards on each would take the focus and the hover from their buttons.
  const seen = (d) => {
    const was = running.has(d), had = ended.has(d);
    if (!d.stopped) {
      running.add(d);
      ended.delete(d);
    } else {
      running.delete(d);
      // A download cancelled or paused by the user just leaves; one already over when the window opened is not news.
      if ((d.succeeded || d.error) && (was || d.startTime >= since)) ended.add(d);
      else ended.delete(d);
    }
    if (was && running.has(d) && !had) tick();
    else if (was !== running.has(d) || had !== ended.has(d)) show();
  };
  const view = { onDownloadAdded: seen, onDownloadChanged: seen, onDownloadRemoved: (d) => { running.delete(d); ended.delete(d); show(); } };
  const ready = Downloads.getList(PrivateBrowsingUtils.isWindowPrivate(win) ? Downloads.PRIVATE : Downloads.PUBLIC);
  ready.then((list) => list.addView(view));
  win.lomoDownloads = () => ready.then((list) => list.removeView(view));
  win.addEventListener("unload", () => win.lomoDownloads?.(), { once: true });
}

// `Ctrl+Alt+Z` is Firefox's own shortcut for its launcher: it is taken before Firefox and before the page, and does what the
// buttons do.
if (win.lomoSidebarKey) win.removeEventListener("keydown", win.lomoSidebarKey, true);
win.lomoSidebarKey = (event) => {
  if (!(event.ctrlKey && event.altKey && event.code === "KeyZ")) return;
  event.preventDefault();
  event.stopPropagation();
  if (!event.repeat) toggle();
};
win.addEventListener("keydown", win.lomoSidebarKey, true);
views.append(expander, viewButton("tabs", "tab", "Tabs"), viewButton("bookmarks", "bookmarks", "Bookmarks"));

// The bookmarks view: a search field and the tree of the three roots (toolbar, menu, other) as rows. Folders open in place
// (the open ones are remembered per window), a click opens the page, a middle or Ctrl click opens it in a new tab. It redraws
// when Places reports a change; one observer per window, replaced on every run.
const { PlacesUtils } = ChromeUtils.importESModule("resource://gre/modules/PlacesUtils.sys.mjs");
const pane = doc.createElementNS(XHTML, "div");
pane.id = "lomo-rail-bookmarks";
pane.dataset.lomo = "bookmarks";
const search = doc.createElementNS(XHTML, "input");
search.type = "search";
search.className = "lomo-search";
search.placeholder = "Search bookmarks";
const list = doc.createElementNS(XHTML, "div");
list.className = "lomo-rows";
pane.append(search, list);
const openFolders = (win.lomoOpenFolders = win.lomoOpenFolders || new Set([PlacesUtils.bookmarks.toolbarGuid]));
const ROOTS = [PlacesUtils.bookmarks.toolbarGuid, PlacesUtils.bookmarks.menuGuid, PlacesUtils.bookmarks.unfiledGuid];
const glyphSpan = (text) => {
  const g = doc.createElementNS(XHTML, "span");
  g.className = "lomo-glyph lomo-row-glyph";
  g.textContent = text;
  return g;
};
const row = (node, depth) => {
  const isFolder = node.typeCode === PlacesUtils.bookmarks.TYPE_FOLDER;
  const r = doc.createElementNS(XHTML, "button");
  r.className = "lomo-row";
  r.style.setProperty("--depth", depth);
  r.title = node.uri || node.title;
  r.addEventListener("contextmenu", (e) => {
    e.preventDefault();
    e.stopPropagation();
    win.lomoMenus?.bookmarkMenu(node.guid, e.screenX, e.screenY).catch((err) => Cu.reportError("lomo-chrome: rail.js: " + err));
  });
  const label = doc.createElementNS(XHTML, "span");
  label.className = "lomo-row-label";
  label.textContent = node.title || node.uri || "";
  if (isFolder) {
    r.append(glyphSpan(openFolders.has(node.guid) ? "folder_open" : "folder"), label);
    r.addEventListener("click", () => {
      if (!openFolders.delete(node.guid)) openFolders.add(node.guid);
      draw();
    });
  } else {
    const icon = doc.createElementNS(XHTML, "img");
    icon.className = "lomo-row-icon";
    icon.src = "page-icon:" + node.uri;
    r.append(icon, label);
    r.addEventListener("click", (e) => win.openTrustedLinkIn(node.uri, e.ctrlKey || e.button === 1 ? "tab" : "current"));
    r.addEventListener("auxclick", (e) => e.button === 1 && win.openTrustedLinkIn(node.uri, "tab"));
  }
  return r;
};
const emit = (nodes, depth, out) => {
  for (const n of nodes) {
    if (n.typeCode === PlacesUtils.bookmarks.TYPE_SEPARATOR) continue;
    out.push(row(n, depth));
    if (n.typeCode === PlacesUtils.bookmarks.TYPE_FOLDER && openFolders.has(n.guid)) emit(n.children || [], depth + 1, out);
  }
};
const flatten = (nodes, out) => {
  for (const n of nodes) {
    if (n.typeCode === PlacesUtils.bookmarks.TYPE_FOLDER) flatten(n.children || [], out);
    else if (n.uri) out.push(n);
  }
  return out;
};
let drawing = 0;
const draw = async () => {
  const mine = ++drawing;
  const trees = await Promise.all(ROOTS.map((g) => PlacesUtils.promiseBookmarksTree(g)));
  if (mine !== drawing) return;
  const NAMES = ["Bookmarks toolbar", "Bookmarks menu", "Other bookmarks"];
  trees.forEach((t, i) => (t.title = NAMES[i]));
  const q = search.value.trim().toLowerCase();
  const rows = [];
  if (q) {
    for (const n of flatten(trees, [])) if ((n.title || "").toLowerCase().includes(q) || n.uri.toLowerCase().includes(q)) rows.push(row(n, 0));
  } else {
    emit(trees, 0, rows);
  }
  list.replaceChildren(...rows);
};
search.addEventListener("input", draw);
const EVENTS = ["bookmark-added", "bookmark-removed", "bookmark-moved", "bookmark-title-changed", "bookmark-url-changed"];
if (win.lomoPlacesObserver) PlacesUtils.observers.removeListener(EVENTS, win.lomoPlacesObserver);
win.lomoPlacesObserver = () => draw();
PlacesUtils.observers.addListener(EVENTS, win.lomoPlacesObserver);
win.addEventListener("unload", () => PlacesUtils.observers.removeListener(EVENTS, win.lomoPlacesObserver), { once: true });
draw();
setView(sm.getAttribute("lomo-view") || "tabs");

const spacer = doc.createElementNS(XHTML, "div");
spacer.className = "lomo-spacer";
spacer.dataset.lomo = "spacer";

wrapper.prepend(views, pane);
// Opened, the page actions are labelled rows under the tab list (the label is hidden at rest).
const windows = group("windows", WINDOWS);
for (const b of windows.querySelectorAll("button")) {
  const label = doc.createElementNS(XHTML, "span");
  label.className = "lomo-row-text";
  label.textContent = b.title;
  b.append(label);
}
// One bar at the bottom: the configurable slots, then the fixed essentials.
wrapper.append(windows, spacer, group("bar", [...slots, ...ESSENTIALS], problems.join("; ")));
return true;
})
