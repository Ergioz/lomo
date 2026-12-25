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
// time of the call the old button is moved under the rail button that was clicked (invisible, not clickable), then put back.
const anchored = (id, fn) => (w, btn) => {
  const a = w.document.getElementById(id);
  if (!a || !btn) return fn(w);
  const r = btn.getBoundingClientRect();
  const props = { position: "fixed", left: r.left + "px", top: r.top + "px", width: r.width + "px", height: r.height + "px", margin: "0", opacity: "0", "pointer-events": "none" };
  a.setAttribute("lomo-anchor", "");
  for (const [k, v] of Object.entries(props)) a.style.setProperty(k, v);
  const restore = () => {
    a.removeAttribute("lomo-anchor");
    for (const k of Object.keys(props)) a.style.removeProperty(k);
    w.document.removeEventListener("popuphidden", restore, true);
  };
  w.document.addEventListener("popuphidden", restore, true);
  w.setTimeout(restore, 15000);
  return fn(w);
};

// The catalogue: id, Material Symbols ligature, label, and what it does. The three groups are made from these ids.
const screenshots = () => ChromeUtils.importESModule("resource:///modules/ScreenshotsUtils.sys.mjs").ScreenshotsUtils;
const CATALOGUE = {
  "downloads": { icon: "download", label: "Downloads", run: anchored("downloads-button", (w) => w.DownloadsPanel.showPanel()) },
  "extensions": { icon: "extension", label: "Extensions", run: anchored("unified-extensions-button", (w) => w.gUnifiedExtensions.togglePanel()) },
  "settings": { icon: "settings", label: "Settings", run: (w) => w.openPreferences() },
  "menu": { icon: "menu", label: "Menu", run: anchored("PanelUI-button", (w) => w.PanelUI.show()) },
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

// The two views of the sidebar, one visible at a time, like the header tabs of `NotchPanelHeader`: "Tabs" (the tab list, the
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
// The rail opens and closes only on a click here (`sidebar.visibility = always-show`): opening it under the pointer made the
// buttons impossible to reach by just moving the mouse over them. Two glyphs, `shadow.css` shows the one that applies.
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
  const state = win.SidebarController && win.SidebarController._state;
  if (state) state.launcherExpanded = !state.launcherExpanded;
  event.stopPropagation();
});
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
wrapper.append(group("windows", WINDOWS), spacer, group("slots", slots, problems.join("; ")), group("essentials", ESSENTIALS));
return true;
})
