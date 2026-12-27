// The browser's page, tab, address field, bookmark and main menus drawn in the notch kit's menu style (hot-reloaded by `lomo-chrome.cfg`; styled by `menus.css`).
// One function expression `(function (win, cfg) { ... })`, run in every browser window; running it again replaces what it built.
// Firefox's native `contentAreaContextMenu` stays the source of truth: its own handlers decide which rows exist and which are
// disabled, and a click runs the native item's command. We only cancel the native popup (right after Firefox has filled it in) and
// open our own panel in the same spot. Submenus open on click or Right arrow, never on hover (the user's decision), in the same
// card: a back row (or Left) returns.
// The main menu is our own list of rows (`win.lomoMenus.appMenu(button)`, called by the rail), not a copy of Firefox's `appMenu`.
(function (win, cfg) {
const doc = win.document;
const XHTML = "http://www.w3.org/1999/xhtml";
if (!doc.getElementById("contentAreaContextMenu")) return false;

if (win.lomoMenus) win.lomoMenus.dispose();

// Native item id -> Material Symbols ligature. A row without an entry gets a dot, so the wells line up.
const ICONS = {
  "context-back": "arrow_back", "context-forward": "arrow_forward", "context-reload": "refresh", "context-stop": "close",
  "context-bookmarkpage": "bookmark_add",
  "context-openlinkincurrent": "open_in_browser", "context-openlinkintab": "tab", "context-openlinkincontainertab": "tab",
  "context-openlink": "open_in_new", "context-openlinkprivate": "visibility_off", "context-openlinkinusercontext-menu": "tab_group",
  "context-previewlink": "preview", "context-openlinkinsplitview": "splitscreen", "context-copy-clean-link": "link", "context-bookmarklink": "bookmark_add", "context-savelink": "download",
  "context-copyemail": "mail", "context-copyphone": "call", "context-copylink": "link", "context-stripOnShareLink": "link",
  "context-media-play": "play_arrow", "context-media-pause": "pause", "context-media-mute": "volume_off", "context-media-unmute": "volume_up",
  "context-media-playbackrate": "speed", "context-media-loop": "repeat", "context-video-fullscreen": "fullscreen",
  "context-leave-dom-fullscreen": "fullscreen_exit", "context-video-pictureinpicture": "picture_in_picture_alt",
  "context-viewvideo": "open_in_new", "context-reloadimage": "refresh", "context-viewimage": "image", "context-saveimage": "download",
  "context-video-saveimage": "photo_camera", "context-savevideo": "download", "context-saveaudio": "download",
  "context-copyimage-contents": "content_copy", "context-copyimage": "link", "context-copyvideourl": "link", "context-copyaudiourl": "link",
  "context-sendimage": "mail", "context-sendvideo": "mail", "context-sendaudio": "mail", "context-imagetext": "text_fields",
  "context-viewimagedesc": "description", "context-setDesktopBackground": "wallpaper",
  "context-savepage": "download", "context-undo": "undo", "context-redo": "redo", "context-cut": "content_cut",
  "context-copy": "content_copy", "context-paste": "content_paste", "context-paste-no-formatting": "content_paste_off",
  "context-delete": "delete", "context-selectall": "select_all", "context-print-selection": "print",
  "context-reveal-password": "visibility", "context-take-screenshot": "screenshot_region",
  "context-add-engine": "add", "context-searchselect": "search", "context-searchselect-private": "search_off",
  "context-translate-selection": "translate", "context-translate-page": "translate", "context-ask-chat": "chat",
  "context-copy-link-to-highlight": "link", "context-copy-clean-link-to-highlight": "link", "context-remove-highlight": "ink_eraser",
  "frame": "web_asset", "context-showonlythisframe": "web_asset", "context-openframeintab": "tab", "context-openframe": "open_in_new",
  "context-reloadframe": "refresh", "context-bookmarkframe": "bookmark_add", "context-saveframe": "download",
  "context-printframe": "print", "context-viewframesource": "code", "context-viewframeinfo": "info",
  "spell-check-enabled": "spellcheck", "spell-add-dictionaries-main": "add", "spell-dictionaries": "language",
  "spell-add-to-dictionary": "add", "spell-undo-add-to-dictionary": "undo", "spell-add-dictionaries": "add",
  "context-viewpartialsource-selection": "code", "context-viewsource": "code",
  // The address field's menu.
  "edit-contextmenu-undo": "undo", "edit-contextmenu-redo": "redo", "edit-contextmenu-cut": "content_cut",
  "edit-contextmenu-copy": "content_copy", "edit-contextmenu-paste": "content_paste", "edit-contextmenu-delete": "delete",
  "edit-contextmenu-select-all": "select_all", "paste-and-go": "arrow_forward", "strip-on-share": "link",
  // The tab menu.
  "context_openANewTab": "add", "context_moveTabToNewGroup": "tab_group", "context_moveSplitViewToNewGroup": "tab_group",
  "context_moveTabToGroup": "tab_group", "context_addTabToGroup": "tab_group", "context_ungroupTab": "tab_ungroup",
  "context_ungroupSplitView": "tab_ungroup", "context_moveTabToSplitView": "splitscreen", "context_separateSplitView": "splitscreen",
  "context_reverseSplitView": "swap_horiz", "context_reloadTab": "refresh", "context_reloadSelectedTabs": "refresh",
  "context_playTab": "play_arrow", "context_playSelectedTabs": "play_arrow", "context_toggleMuteTab": "volume_off",
  "context_toggleMuteSelectedTabs": "volume_off", "context_pinTab": "keep", "context_unpinTab": "keep_off",
  "context_pinSelectedTabs": "keep", "context_unpinSelectedTabs": "keep_off", "context_unloadTab": "bedtime",
  "context_duplicateTab": "content_copy", "context_duplicateTabs": "content_copy", "context_askChat": "chat",
  "context_bookmarkSelectedTabs": "bookmark_add", "context_bookmarkTab": "bookmark_add", "context_moveTabOptions": "open_with",
  "context_openTabInWindow": "open_in_new", "context_openTabInMiniWindow": "pip", "context_moveToStart": "first_page", "context_moveToEnd": "last_page",
  "context_reopenInContainer": "tab", "context_selectAllTabs": "select_all", "context_shareSelectedTabs": "share",
  "context_closeTab": "close", "context_closeDuplicateTabs": "close", "context_closeTabOptions": "close_fullscreen",
  "context_undoCloseTab": "undo", "context_fullscreenAutohide": "fullscreen", "context_fullscreenExit": "fullscreen_exit",
  // The developer tools and the help items (submenus of the main menu).
  "menu_devToolbox": "code", "menu_taskManager": "monitoring", "menu_devtools_remotedebugging": "cast", "menu_browserToolbox": "build",
  "menu_browserConsole": "terminal", "menu_responsiveUI": "devices", "menu_eyedropper": "colorize", "menu_pageSource": "code",
  "extensionsForDevelopers": "extension", "menu_openHelp": "help", "help_reportBrokenSite": "broken_image", "feedbackPage": "chat",
  "helpSafeMode": "healing", "troubleShooting": "info", "menu_HelpPopup_reportPhishingtoolmenu": "report", "helpSwitchDevice": "devices",
  "aboutName": "info", "helpPolicySupport": "support",
  "context-inspect": "frame_inspect", "context-inspect-a11y": "accessibility_new", "context-use-mini-window": "pip",
  
};

// Rows that destroy something get the soft danger fill.
const DANGER = new Set(["context_closeTab"]);

// A caption (LINK, PAGE ...) comes from the first row of a group, matched by id; a group with no match has none.
const CAPTIONS = [
  [/^context-(openlink|bookmarklink|savelink|copylink|copyemail|copyphone|previewlink)/, "LINK"],
  [/^context-(media|video|viewvideo|savevideo|saveaudio|leave-dom|copyvideourl|copyaudiourl)/, "MEDIA"],
  [/^context-(reloadimage|viewimage|saveimage|copyimage|sendimage|imagetext|setDesktop)/, "IMAGE"],
  [/^context-(undo|redo|cut|copy|paste|delete|selectall|pdfjs)/, "EDIT"],
  [/^context-(savepage|take-screenshot|translate|print|viewsource|viewpartial)/, "PAGE"],
  [/^spell/, "SPELLING"],
  [/^context-(searchselect|add-engine)/, "SEARCH"],
  [/^(frame|context-showonlythisframe|context-reloadframe)/, "FRAME"],
];

const el = (tag, cls, text) => {
  const e = doc.createElementNS(XHTML, tag);
  if (cls) e.className = cls;
  if (text) e.textContent = text;
  return e;
};
const glyph = (name, cls) => el("span", "lm-glyph" + (cls ? " " + cls : ""), name);

const isShown = (n, root) => {
  for (let e = n; e && e !== root; e = e.parentElement) if (e.hidden) return false;
  return true;
};

// The visible rows of a native popup, as plain data. Separators collapse (none first, last or doubled).
const collect = (popup) => {
  const rows = [];
  const push = (n) => {
    if (!isShown(n, popup)) return;
    if (/^context[-_]send(link|page|tab)todevice$/i.test(n.id)) return; // no Sync here: its only content is a sign-in prompt
    const tag = n.localName;
    if (tag === "menuseparator") {
      if (rows.length && rows[rows.length - 1].kind !== "sep") rows.push({ kind: "sep" });
    } else if (tag === "menugroup") {
      const items = [...n.children].filter((c) => isShown(c, popup));
      if (items.length) rows.push({ kind: "icons", items: items.map((c) => rowOf(c)) });
    } else if (tag === "menuitem" || tag === "menu") {
      rows.push(rowOf(n));
    }
  };
  for (const c of popup.children) push(c);
  while (rows.length && rows[rows.length - 1].kind === "sep") rows.pop();
  return rows;
};

const shortcutText = (n) => {
  try {
    const keyId = n.getAttribute("key");
    const key = keyId && doc.getElementById(keyId);
    if (key) return ChromeUtils.importESModule("resource://gre/modules/ShortcutUtils.sys.mjs").ShortcutUtils.prettifyShortcut(key);
  } catch (e) { /* no shortcut shown */ }
  return n.getAttribute("acceltext") || "";
};

const rowOf = (n) => ({
  kind: n.localName === "menu" ? "menu" : "item",
  node: n,
  id: n.id,
  // The icon row's items carry their name as `aria-label`, not as `label`.
  label: n.label || n.getAttribute("label") || n.getAttribute("aria-label") || n.getAttribute("tooltiptext") || n.id,
  // A row's `<command>` can be disabled while the row is not yet: Firefox copies it over only when its own popup shows.
  disabled: n.disabled || n.getAttribute("disabled") === "true"
    || doc.getElementById(n.getAttribute("command") || "")?.getAttribute("disabled") === "true",
  checked: n.getAttribute("checked") === "true",
  type: n.getAttribute("type"),
  key: n.localName === "menu" ? "" : shortcutText(n),
});

const captionFor = (row) => {
  if (row && row.cap) return row.cap;
  if (!row || !row.id) return "";
  for (const [re, text] of CAPTIONS) if (re.test(row.id)) return text;
  return "";
};

// A row whose label Firefox sets late (`data-l10n-id` on a popup that never gets shown) has no text yet: wait for Fluent.
const translated = (popup) => {
  const pending = [...popup.querySelectorAll("[data-l10n-id]")].filter((n) => !n.getAttribute("label") && isShown(n, popup));
  return pending.length && doc.l10n ? Promise.resolve(doc.l10n.translateElements(pending)).catch(() => {}) : Promise.resolve();
};

const live = new Set(); // open panels, outermost first

const closeAll = () => { for (const p of [...live].reverse()) try { p.hidePopup(); } catch (e) { /* already closed */ } };

// One card: `rows` from `collect`. `pos` = {x, y} in screen CSS pixels, or {anchor} for a button's menu. `beforeCommand`
// runs before a native row's command.
const openCard = (rows, pos, onDone, beforeCommand) => {
  let title = null; // the label of the submenu on show
  const panel = doc.createXULElement("panel");
  panel.className = "lomo-menu";
  panel.setAttribute("noautofocus", "false");
  panel.setAttribute("consumeoutsideclicks", "never");
  const wrap = el("div", "lm-wrap");
  const card = el("div", "lm-card");
  card.tabIndex = -1;
  const fadeTop = el("div", "lm-fade lm-fade-top");
  const fadeBottom = el("div", "lm-fade lm-fade-bottom");
  const thumb = el("div", "lm-thumb");
  wrap.append(card, fadeTop, fadeBottom, thumb);
  panel.append(wrap);

  const actives = []; // rows that can be focused, in order
  let active = -1;
  const setActive = (i, scroll) => {
    if (actives[active]) actives[active].el.classList.remove("lm-active", "lm-kbd");
    active = i;
    if (actives[i]) {
      actives[i].el.classList.add("lm-active");
      // `scroll` is set by the keys only: they add the accent bar.
      if (scroll) {
        actives[i].el.classList.add("lm-kbd");
        actives[i].el.scrollIntoView({ block: "nearest" });
      }
    }
  };

  // A submenu takes the place of the rows in the same card, under a back row (entry `menu`). `trail` holds the pages above.
  const trail = [];
  let turn = 0; // drops a submenu whose rows arrive after the user has moved on

  const render = (current) => {
    card.textContent = "";
    actives.length = 0;
    active = -1;
    if (title !== null) {
      const back = el("div", "lm-item lm-back");
      const well = el("span", "lm-well");
      well.append(glyph("arrow_back"));
      back.append(well, el("span", "lm-text", title));
      back.addEventListener("click", () => pop(false));
      back.addEventListener("mousemove", () => setActive(0));
      actives.push({ el: back, row: { kind: "back" } });
      // Stays at the top while the rows under it scroll.
      const head = el("div", "lm-head");
      head.append(back);
      card.append(head);
    }
    build();
    card.scrollTop = 0;
    if (current !== undefined) setActive(current, true);
    updateFades();
    // The page changed height: a button's card goes back against its button, one at the pointer may have to move up.
    if (panel.state === "open") win.requestAnimationFrame(() => (pos.anchor ? panel.moveToAnchor(pos.anchor, "before_end", 0, -6) : place()));
  };

  const push = (label, inner, byKey) => {
    if (!inner.length || !panel.isConnected) return;
    trail.push({ rows, title, from: active });
    // The card keeps the width it has: a narrower page would move its edge under the pointer.
    wrap.style.minWidth = wrap.offsetWidth + "px";
    rows = inner;
    title = label;
    render(byKey ? 1 : undefined);
  };

  const pop = (byKey) => {
    const last = trail.pop();
    if (!last) return;
    turn++;
    ({ rows, title } = last);
    render(byKey ? last.from : undefined);
  };

  const run = (row, byKey) => {
    if (row.disabled) return;
    if (row.kind === "back") return pop(byKey);
    if (row.kind === "menu") {
      const mine = ++turn;
      const open = (inner) => { if (mine === turn) push(row.label, inner, byKey); };
      if (row.rows) {
        Promise.resolve(row.rows()).then(open).catch((e) => Cu.reportError("lomo-chrome: menus.js: " + e));
        return;
      }
      const popupNode = row.node.menupopup || row.node.querySelector("menupopup");
      if (!popupNode) return;
      // Dynamic submenus (containers, devices) fill themselves on their own popupshowing.
      popupNode.dispatchEvent(new win.Event("popupshowing", { bubbles: true }));
      translated(popupNode).then(() => open(collect(popupNode)));
      return;
    }
    // Our own rows (the main menu) carry their command. A `stay` row (zoom) leaves the menu open and refreshes its label.
    if (row.act) {
      if (row.stay) {
        row.act();
        win.setTimeout(() => { const z = card.querySelector(".lm-zoom"); if (z) z.textContent = zoomText(); }, 50);
        return;
      }
      closeAll();
      win.setTimeout(row.act, 0);
      return;
    }
    // A native command may need Firefox's `gContextMenu`, which dies on the native popup's hiding: run first, clean up after.
    if (beforeCommand) beforeCommand();
    try { row.node.doCommand(); } catch (e) { Cu.reportError("lomo-chrome: menus.js: " + e); }
    closeAll();
  };

  const build = () => {
    let lastCap = "";
    let startOfGroup = true;
    for (let i = 0; i < rows.length; i++) {
      const row = rows[i];
      if (row.kind === "sep") {
        card.append(el("div", "lm-sep"));
        startOfGroup = true;
        continue;
      }
      if (startOfGroup && row.kind !== "icons") {
        // A caption that repeats the one above (two PAGE groups in a row) is dropped.
        const cap = captionFor(row);
        if (cap && cap !== lastCap) card.append(el("div", "lm-cap", cap));
        if (cap) lastCap = cap;
      }
      startOfGroup = false;
      if (row.kind === "zoom") {
        const line = el("div", "lm-item lm-zoomrow");
        const well = el("span", "lm-well");
        well.append(glyph("zoom_in"));
        const strip = el("span", "lm-strip");
        for (const item of row.items) {
          const b = el("span", "lm-step");
          b.title = item.label;
          if (item.text) { b.textContent = item.text; b.classList.add("lm-zoom"); } else b.append(glyph(item.icon));
          b.addEventListener("click", () => run(item));
          b.addEventListener("mousemove", () => setActive(actives.findIndex((a) => a.el === b)));
          // `group`: Up and Down take the three as one step, Left and Right move among them.
          actives.push({ el: b, row: item, group: row });
          strip.append(b);
        }
        line.append(well, el("span", "lm-text", "Zoom"), strip);
        card.append(line);
        continue;
      }
      if (row.kind === "icons") {
        const bar = el("div", "lm-icons");
        for (const item of row.items) {
          const b = el("div", "lm-icon");
          b.title = item.label;
          b.append(glyph(ICONS[item.id] || "circle"));
          if (item.disabled) b.classList.add("lm-disabled");
          b.addEventListener("click", () => run(item));
          actives.push({ el: b, row: item, group: row });
          b.addEventListener("mousemove", () => setActive(actives.findIndex((a) => a.el === b)));
          bar.append(b);
        }
        card.append(bar);
        continue;
      }
      const item = el("div", "lm-item");
      if (row.disabled) item.classList.add("lm-disabled");
      if (row.danger || DANGER.has(row.id)) item.classList.add("lm-danger");
      const well = el("span", "lm-well");
      if (row.dot) {
        // Firefox's own group colours, as in the tab list.
        const dot = el("span", "lm-dot" + (row.hollow ? " lm-hollow" : ""));
        dot.style.setProperty("--dot", `var(--tab-group-${row.dot})`);
        well.append(dot);
      } else if (row.img) {
        const image = el("img");
        image.src = row.img;
        image.width = image.height = 16;
        well.append(image);
      } else well.append(glyph(row.icon || ICONS[row.id] || "circle"));
      const text = el("span", "lm-text", row.label);
      item.append(well, text);
      if (row.key) item.append(el("span", "lm-key", row.key));
      if (row.checked) item.append(glyph(row.type === "radio" ? "radio_button_checked" : "check", "lm-state"));
      if (row.kind === "menu") item.append(glyph("chevron_right", "lm-state"));
      item.addEventListener("click", () => run(row));
      item.addEventListener("mousemove", () => {
        const idx = actives.findIndex((a) => a.el === item);
        if (idx !== active) setActive(idx);
      });
      actives.push({ el: item, row });
      card.append(item);
    }
  };
  const move = (dir) => {
    if (!actives.length) return;
    let i = active;
    const from = actives[active] && actives[active].group;
    for (let n = 0; n < actives.length; n++) {
      i = (i + dir + actives.length) % actives.length;
      if (!actives[i].row.disabled && !(from && actives[i].group === from)) break;
    }
    const to = actives[i].group;
    if (to) i = actives.findIndex((x) => x.group === to);
    setActive(i, true);
  };
  const sideways = (a, dir) => {
    for (let i = active + dir; actives[i] && actives[i].group === a.group; i += dir) {
      if (!actives[i].row.disabled) return setActive(i, true);
    }
  };
  panel.addEventListener("keydown", (e) => {
    const a = actives[active];
    switch (e.key) {
      case "ArrowDown": move(1); break;
      case "ArrowUp": move(-1); break;
      case "Home": setActive(actives.findIndex((x) => !x.row.disabled), true); break;
      case "End": setActive(actives.length - 1, true); break;
      case "Enter": case " ": if (a) run(a.row, true); break;
      case "ArrowRight": if (a && a.group) sideways(a, 1); else if (a && a.row.kind === "menu") run(a.row, true); break;
      case "ArrowLeft": if (a && a.group) sideways(a, -1); else pop(true); break;
      default: return;
    }
    e.preventDefault();
    e.stopPropagation();
  });

  // A long card: a fade on each edge with more rows, and the thumb of the entry `scrollbar`, shown while scrolling or with
  // the pointer on the right edge. Both start under the pinned back row.
  function updateFades() {
    const head = card.querySelector(".lm-head");
    const above = head ? head.offsetHeight : 0;
    card.style.scrollPadding = above + "px 0 20px";
    fadeTop.style.top = above + "px";
    fadeTop.style.borderRadius = above ? "0" : "";
    fadeTop.classList.toggle("lm-on", card.scrollTop > 1);
    fadeBottom.classList.toggle("lm-on", card.scrollTop + card.clientHeight < card.scrollHeight - 1);
    const hidden = card.scrollHeight - card.clientHeight;
    thumb.hidden = hidden <= 1;
    if (thumb.hidden) return;
    const track = card.clientHeight - above - 12;
    const size = Math.max(24, (track * card.clientHeight) / card.scrollHeight);
    thumb.style.height = size + "px";
    thumb.style.top = (above || 6) + (track - size) * (card.scrollTop / hidden) + "px";
  }
  let fading = 0;
  card.addEventListener("scroll", () => {
    updateFades();
    thumb.classList.add("lm-on");
    win.clearTimeout(fading);
    fading = win.setTimeout(() => thumb.classList.remove("lm-on"), 800);
  });
  wrap.addEventListener("mousemove", (e) => {
    thumb.classList.toggle("lm-near", e.clientX >= wrap.getBoundingClientRect().right - 12);
  });
  wrap.addEventListener("mouseleave", () => thumb.classList.remove("lm-near"));

  const place = () => {
    // Clamp into the window: never taller than the window minus 10 on each side, never across its edges.
    const top = win.mozInnerScreenY + 10;
    const left = win.mozInnerScreenX + 10;
    const maxH = win.innerHeight - 20;
    // A button's menu is placed by the platform against its button: moving it afterwards is not always honoured.
    // The layout size: a bounding rect would include the scale of the opening animation and come out 4% short.
    const r = { width: wrap.offsetWidth, height: wrap.offsetHeight };
    let x = pos.x;
    let y = pos.y;
    if (x + r.width > left + win.innerWidth - 20) x = x - r.width;
    x = Math.max(left, x);
    // No room below: the card opens upwards from the pointer, as it does sideways (the address bar is at the bottom).
    if (y + r.height > top + maxH) y = y - r.height;
    y = Math.min(y, top + maxH - Math.min(r.height, maxH));
    y = Math.max(top, y);
    panel.moveTo(x, y);
  };
  panel.addEventListener("popupshown", () => {
    // A button's menu is placed by the platform against its button: moving it afterwards is not always honoured.
    if (!pos.anchor) place();
    updateFades();
    win.requestAnimationFrame(() => {
      wrap.classList.add("lm-in");
      card.focus();
    });
  });
  panel.addEventListener("popuphidden", (e) => {
    if (e.target !== panel) return;
    live.delete(panel);
    panel.remove();
    if (onDone) onDone();
  });

  (doc.getElementById("mainPopupSet") || doc.documentElement).append(panel);
  live.add(panel);
  render();
  card.style.maxHeight = win.innerHeight - 20 + "px";
  // 6 above the button (it sits at the foot of the sidebar), right edges aligned.
  if (pos.anchor) panel.openPopup(pos.anchor, "before_end", 0, -6, false, false);
  else panel.openPopupAtScreen(pos.x, pos.y, false);
  return panel;
};

// The place of the pointer. The page menu is opened by Firefox through `openPopupAtScreen` (wrapped below); the tab menu is
// opened by the popup manager from a `contextmenu` event on the tab, whose screen position is the same one.
let lastPos = null;
const onContext = (e) => { lastPos = { x: e.screenX, y: e.screenY }; };
doc.addEventListener("contextmenu", onContext, true);

const sources = ["contentAreaContextMenu", "tabContextMenu"].map((id) => doc.getElementById(id)).filter(Boolean);
const undo = [];
const takeOver = (native) => {
  const origOpen = native.openPopupAtScreen;
  native.openPopupAtScreen = function (x, y, ...rest) {
    lastPos = { x, y };
    return origOpen.call(this, x, y, ...rest);
  };
  const onShowing = (event) => {
    if (event.target !== native || event.defaultPrevented) return;
    if (!collect(native).length) return;
    event.preventDefault();
    closeAll();
    const pos = lastPos || { x: win.mozInnerScreenX + 40, y: win.mozInnerScreenY + 40 };
    lastPos = null;
    translated(native).then(() => {
      openCard(collect(native), pos, () => {
        // Firefox's own cleanup (it clears `gContextMenu`, `contextTab`), delayed so a command that runs async still finds it.
        win.setTimeout(() => native.dispatchEvent(new win.Event("popuphiding")), 150);
      });
    });
  };
  native.addEventListener("popupshowing", onShowing);
  undo.push(() => {
    native.removeEventListener("popupshowing", onShowing);
    delete native.openPopupAtScreen;
  });
};
sources.forEach(takeOver);

// The address field's menu (entry `menu`, research menu.md round 11). Firefox builds `#textbox-contextmenu` on first use and
// shares it with every input of the window, so it is caught on the way up and only for the address field. Its commands act on
// whatever has focus: the field gets it back before a command runs, and the bar stays down while our panel holds it.
const onField = (event) => {
  const native = event.target;
  const field = win.gURLBar.inputField;
  if (native.id !== "textbox-contextmenu" || event.defaultPrevented || win.EditContextMenu.input !== field) return;
  event.preventDefault();
  closeAll();
  const pos = lastPos || { x: win.mozInnerScreenX + 40, y: win.mozInnerScreenY + 40 };
  lastPos = null;
  const bar = doc.getElementById("navigator-toolbox");
  // "Paste and Go" gets its name after reading the clipboard (it may read "Paste and Search"): give it one frame or two.
  new Promise((done) => win.setTimeout(done, 50)).then(() => translated(native)).then(() => {
    bar.setAttribute("lomo-menu-open", "");
    openCard(fieldRows(native), pos, () => {
      bar.removeAttribute("lomo-menu-open");
      // Closed with nothing else taking over (Esc, a command): the field has the focus again, as with the native menu.
      const now = doc.activeElement;
      if (!now || now === doc.body || now === doc.documentElement) field.focus();
    }, () => field.focus());
  });
};
doc.addEventListener("popupshowing", onField);
undo.push(() => doc.removeEventListener("popupshowing", onField));

// The search engine picker (research `engine-picker.md`) stays Firefox's panel. Its rows are `panel-item`s, styled from inside
// their shadow roots; the card is opened against the address bar card instead of the magnifier: 6 above the pill, 6 below the
// bar and as wide as it in the sidebar. The bar stays whole while it is open (`lomo-menu-open`).
const PICKER_ROW = `
:host { position: relative; display: flex; }
:host::before { content: ""; position: absolute; left: 4px; top: 4px; width: 22px; height: 22px; border-radius: 4px; background: color-mix(in srgb, var(--n-fg) 12%, transparent); }
button { position: relative; align-items: center; height: 30px !important; min-height: 30px !important; margin: 0 0 1px !important; padding: 0 8px 0 34px !important; border: 0 !important; border-radius: 6px !important; background-color: transparent !important; background-position: 7px center !important; background-size: 16px !important; color: var(--n-fg) !important; fill: var(--n-muted) !important; font: inherit; outline: none !important; }
button:hover, button:focus-visible { background-color: var(--w-current) !important; }
button:focus-visible::before { content: ""; position: absolute; left: 0; top: 8px; width: 2px; height: 14px; border-radius: 1px; background: var(--n-accent); }
.shortcut, slot[name="shortcut"] { display: none; }`;
const pickerSheet = new win.CSSStyleSheet();
pickerSheet.replaceSync(PICKER_ROW);
const pickerRows = (list) => {
  for (const item of list.querySelectorAll("panel-item")) {
    const root = item.shadowRoot;
    if (root && !root.adoptedStyleSheets.includes(pickerSheet)) root.adoptedStyleSheets = [...root.adoptedStyleSheets, pickerSheet];
  }
  // Groups are said by caption and space, no lines. Firefox's `::slotted(hr:not([hidden]))` outranks a sheet of ours.
  for (const hr of list.querySelectorAll("hr")) hr.hidden = true;
  // Firefox heads the engines only ("Search with:"): no colon, and the places to search in get a caption too.
  const head = list.querySelector(".searchmode-switcher-panel-description:not([data-lomo])");
  if (head && head.textContent.trim().endsWith(":")) head.textContent = head.textContent.trim().slice(0, -1);
  const first = list.querySelector(".searchmode-switcher-local");
  if (first && !list.querySelector(".searchmode-switcher-panel-description[data-lomo]")) {
    const caption = doc.createElementNS(XHTML, "div");
    caption.className = "searchmode-switcher-panel-description";
    caption.dataset.lomo = "";
    caption.textContent = "Search in";
    first.before(caption);
  }
};
const pickers = new Set();
// The list says `showing` before it opens its panel (`popupshowing` comes too late to change the anchor).
const onPicker = (event) => {
  const list = event.target;
  const panel = list.parentElement;
  if (!panel?.classList.contains("searchmode-switcher-panel")) return;
  const bar = doc.getElementById("navigator-toolbox");
  bar.setAttribute("lomo-menu-open", "");
  pickerRows(list);
  if (pickers.has(panel)) return;
  pickers.add(panel);
  // The engines are listed after the panel starts to open.
  const watch = new win.MutationObserver(() => pickerRows(list));
  watch.observe(list, { childList: true, subtree: true, characterData: true });
  // `panel-list` opens the panel under the magnifier: the same call, against the bar card.
  const native = panel.openPopup;
  panel.openPopup = function (anchor, position, x, y, ...rest) {
    if (!anchor || !bar.contains(anchor)) return native.call(this, anchor, position, x, y, ...rest);
    const box = bar.getBoundingClientRect();
    const inSidebar = box.top < win.innerHeight / 2;
    const width = (inSidebar ? box.width : 256) + "px";
    for (const p of ["width", "min-width", "max-width"]) list.style.setProperty(p, width, "important");
    const left = inSidebar ? 0 : anchor.getBoundingClientRect().left - box.left;
    return native.call(this, bar, inSidebar ? "after_start" : "before_start", left, inSidebar ? 6 : -6, ...rest);
  };
  undo.push(() => {
    watch.disconnect();
    delete panel.openPopup;
    pickers.delete(panel);
  });
};
const onPickerHidden = (event) => {
  if (event.target.classList?.contains("searchmode-switcher-panel")) doc.getElementById("navigator-toolbox").removeAttribute("lomo-menu-open");
};
doc.addEventListener("showing", onPicker, true);
doc.addEventListener("popuphidden", onPickerHidden);
undo.push(() => {
  doc.removeEventListener("showing", onPicker, true);
  doc.removeEventListener("popuphidden", onPickerHidden);
});

// The find bar's options are icon buttons (`userChrome.css`): their names, which Firefox keeps in `label`, become tooltips.
const onFindBar = (event) => {
  for (const box of event.target.querySelectorAll("checkbox")) box.setAttribute("tooltiptext", box.getAttribute("label"));
};
doc.addEventListener("findbaropen", onFindBar);
undo.push(() => doc.removeEventListener("findbaropen", onFindBar));

// Notification bars (research `notification-bar.md`): Firefox puts their toolbar in the toolbox, which here is the address bar
// card, off screen below the pill. It moves to the body (`userChrome.css` places it), and each message is styled from inside.
const NOTICE = `
:host { box-sizing: border-box; min-height: 38px; border: 0 !important; border-radius: 12px !important; background: var(--w-card) !important; color: var(--n-fg) !important; box-shadow: none !important; outline: none !important; }
.container { box-sizing: border-box; min-height: 38px !important; padding: 6px !important; gap: 8px !important; align-items: center !important; }
.icon-container { display: flex !important; align-items: center !important; align-self: center !important; height: 26px !important; margin: 0 0 0 6px !important; padding: 0 !important; }
.icon { width: 16px !important; height: 16px !important; margin: 0 !important; -moz-context-properties: fill, stroke; fill: var(--n-accent) !important; stroke: var(--w-card) !important; color: var(--n-accent) !important; }
:host([type="critical"]) .icon { fill: var(--n-danger) !important; color: var(--n-danger) !important; }
.content { margin: 0 !important; padding: 0 !important; gap: 8px !important; align-items: center !important; }
.text-container, .text-content { min-height: 0 !important; margin: 0 !important; padding: 0 !important; }
.actions { margin: 0 0 0 auto !important; padding: 0 !important; }
.close { align-self: center !important; margin: 0 !important; }
.close::part(button) { width: 26px !important; height: 26px !important; min-width: 0 !important; min-height: 0 !important; border-radius: 6px !important; }`;
const notices = doc.getElementById("notifications-toolbar");
if (notices) {
  const sheet = new win.CSSStyleSheet();
  sheet.replaceSync(NOTICE);
  // A message draws its shadow root a moment after it is inserted.
  const dress = () => {
    for (const message of notices.querySelectorAll("notification-message")) {
      const root = message.shadowRoot;
      if (root && !root.adoptedStyleSheets.includes(sheet)) root.adoptedStyleSheets = [...root.adoptedStyleSheets, sheet];
    }
  };
  const watch = new win.MutationObserver(dress);
  watch.observe(notices, { childList: true, subtree: true });
  const home = notices.parentElement;
  doc.body.append(notices);
  dress();
  undo.push(() => {
    watch.disconnect();
    home.append(notices);
  });
}

// Panels that Firefox anchors to an icon of the address field: at rest that icon is hidden (the panel fails to open) or sits in
// the pill (the panel opens off screen). They open against the bar card instead: 6 above it, centred, or 6 below it in the
// sidebar, attached by their centres so the card stays put while the pill widens. Permission prompts and the other doorhangers
// (research `permission-prompt.md`), and the star's bookmark panel (research `dialog.md`).
const hangOnBar = (panel) => {
  if (!panel) return;
  const bar = doc.getElementById("navigator-toolbox");
  const native = panel.openPopup;
  panel.openPopup = function (anchor, position, x, y, ...rest) {
    bar.setAttribute("lomo-menu-open", "");
    const inSidebar = bar.getBoundingClientRect().top < win.innerHeight / 2;
    return native.call(this, bar, inSidebar ? "after_start" : "topcenter bottomcenter", 0, inSidebar ? 6 : -6, ...(typeof position === "object" ? [] : rest));
  };
  const hidden = (event) => {
    if (event.target === panel) bar.removeAttribute("lomo-menu-open");
  };
  panel.addEventListener("popuphidden", hidden);
  undo.push(() => {
    delete panel.openPopup;
    panel.removeEventListener("popuphidden", hidden);
  });
};
hangOnBar(win.PopupNotifications?.panel);
// Firefox throws before opening the star's panel when no anchor icon is visible (`Ctrl+D` did nothing): the anchor is the bar.
if (win.BookmarkingUI && win.StarUI) {
  const before = Object.getOwnPropertyDescriptor(win.BookmarkingUI, "anchor");
  Object.defineProperty(win.BookmarkingUI, "anchor", { configurable: true, enumerable: true, get: () => doc.getElementById("navigator-toolbox") });
  if (before) undo.push(() => Object.defineProperty(win.BookmarkingUI, "anchor", before));
  hangOnBar(win.StarUI.panel);
}

// Which tab shows an internal page: there the pill is away at rest (`userChrome.css`). The address says it, so an error page,
// which keeps the site's address, is not one; the empty pages, where the bar is what one types in, are not either.
const INTERNAL = /^about:(?!blank|newtab|home|privatebrowsing)/;
const markInternal = () => doc.documentElement.toggleAttribute("lomo-internal", INTERNAL.test(win.gBrowser.selectedBrowser.currentURI.spec));
const moves = { onLocationChange: (browser) => { if (browser === win.gBrowser.selectedBrowser) markInternal(); } };
win.gBrowser.addTabsProgressListener(moves);
win.gBrowser.tabContainer.addEventListener("TabSelect", markInternal);
markInternal();
undo.push(() => {
  win.gBrowser.removeTabsProgressListener(moves);
  win.gBrowser.tabContainer.removeEventListener("TabSelect", markInternal);
  doc.documentElement.removeAttribute("lomo-internal");
});

// Cut, copy, paste and delete in the icon bar, then what concerns the address, then the rest of the editing. A row that is
// not one of these (add a search engine, forget an autofilled address) keeps its place at the end.
const fieldRows = (native) => {
  const rows = collect(native);
  const taken = new Set();
  const pick = (...ids) => ids.map((id) => rows.find((r) => r.id === id)).filter(Boolean).map((r) => (taken.add(r), r));
  const edit = (...names) => pick(...names.map((n) => "edit-contextmenu-" + n));
  const bar = edit("cut", "copy", "paste", "delete");
  const address = pick("paste-and-go", "strip-on-share").map((r) => (r.label === r.id ? { ...r, label: "Paste and Go" } : r));
  const editing = group("EDIT", edit("undo", "redo", "select-all"));
  const rest = rows.filter((r) => r.kind !== "sep" && !taken.has(r));
  return [{ kind: "icons", items: bar }, ...join(address, editing, rest)];
};

// The main menu: what the sidebar lacks is on the first card, what it already has sits under More (entry `menu`, research
// menu.md round 3). Shortcuts are read from Firefox's own `<key>` elements.
const zoomText = () => Math.round(win.ZoomManager.zoom * 100) + "%";
const keyText = (keyId) => {
  const key = doc.getElementById(keyId);
  if (!key) return "";
  try { return ChromeUtils.importESModule("resource://gre/modules/ShortcutUtils.sys.mjs").ShortcutUtils.prettifyShortcut(key); }
  catch (e) { return ""; }
};
const cmd = (icon, label, act, keyId) => ({ kind: "item", icon, label, act, key: keyId ? keyText(keyId) : "" });
const sub = (icon, label, rows) => ({ kind: "menu", icon, label, rows, key: "" });
const SEP = { kind: "sep" };
const cap = (text, row) => ({ ...row, cap: text });
const none = (label) => ({ kind: "item", icon: "remove", label, disabled: true, key: "" });

// A page row with the site's own icon. A group of rows starts with its caption; `join` keeps one line of space between groups.
const site = (title, url, act) => ({ ...cmd("public", title || url, act), img: url ? "page-icon:" + url : "" });
const group = (text, list) => list.map((r, i) => (i ? r : cap(text, r)));
const join = (...lists) => lists.filter((l) => l.length).flatMap((l, i) => (i ? [SEP, ...l] : l));

// The history by time (entry `menu`): the tabs closed last (a click reopens one), then today's pages and yesterday's.
const historyRows = () => {
  const { PlacesUtils } = ChromeUtils.importESModule("resource://gre/modules/PlacesUtils.sys.mjs");
  const closed = win.SessionStore.getClosedTabDataForWindow(win).slice(0, 3).map((tab, i) => {
    const entry = tab.state.entries[(tab.state.index || tab.state.entries.length) - 1];
    return site(tab.title, entry && entry.url, () => win.SessionStore.undoCloseTab(win, i));
  });
  const query = PlacesUtils.history.getNewQuery();
  const options = PlacesUtils.history.getNewQueryOptions();
  options.sortingMode = options.SORT_BY_DATE_DESCENDING;
  options.maxResults = 100;
  const root = PlacesUtils.history.executeQuery(query, options).root;
  root.containerOpen = true;
  const midnight = new Date().setHours(0, 0, 0, 0);
  const before = new Date(midnight - 1).setHours(0, 0, 0, 0);
  const today = [], yesterday = [], earlier = [];
  for (let i = 0; i < root.childCount; i++) {
    const node = root.getChild(i);
    const time = node.time / 1000;
    const [list, most] = time >= midnight ? [today, 4] : time >= before ? [yesterday, 3] : [earlier, 4];
    if (list.length < most) list.push(site(node.title, node.uri, () => win.openTrustedLinkIn(node.uri, "current")));
  }
  root.containerOpen = false;
  // Older pages only show when there is nothing from the last two days.
  const pages = join(group("TODAY", today), group("YESTERDAY", yesterday));
  const rows = join(group("CLOSED TABS", closed), pages.length ? pages : group("EARLIER", earlier));
  return join(rows.length ? rows : [none("No history")], [cmd("history", "Manage History", () => win.PlacesCommandHook.showPlacesOrganizer("History"))]);
};

// The bookmarks as they are filed (entry `menu`): the toolbar's content, then the rest; a folder opens in the same card.
const bookmarkRows = async () => {
  const { PlacesUtils } = ChromeUtils.importESModule("resource://gre/modules/PlacesUtils.sys.mjs");
  const rowsOf = (children) => {
    const rows = [];
    for (const node of children || []) {
      if (node.type === PlacesUtils.TYPE_X_MOZ_PLACE_CONTAINER) rows.push(folder(node.title || "Unnamed folder", node.children));
      else if (node.type === PlacesUtils.TYPE_X_MOZ_PLACE_SEPARATOR) { if (rows.length && rows[rows.length - 1] !== SEP) rows.push(SEP); }
      else if (!node.uri.startsWith("place:")) rows.push(site(node.title, node.uri, () => win.openTrustedLinkIn(node.uri, "current")));
    }
    if (rows[rows.length - 1] === SEP) rows.pop();
    return rows;
  };
  const folder = (title, children) => sub("folder", title, () => { const rows = rowsOf(children); return rows.length ? rows : [none("Empty folder")]; });
  const tree = async (guid) => (await PlacesUtils.promiseBookmarksTree(guid)).children || [];
  const { toolbarGuid, unfiledGuid, menuGuid } = PlacesUtils.bookmarks;
  const [toolbar, other, menu] = await Promise.all([toolbarGuid, unfiledGuid, menuGuid].map(tree));
  const rest = rowsOf(other);
  if (menu.length) rest.push(folder("Bookmarks Menu", menu));
  const filed = join(group("TOOLBAR", rowsOf(toolbar)), group("OTHER", rest));
  return join(filed.length ? filed : [none("No bookmarks")], [
    cmd("bookmark_add", "Bookmark This Page", () => win.PlacesCommandHook.bookmarkPage(), "addBookmarkAsKb"),
    cmd("bookmarks", "Manage Bookmarks", () => win.PlacesCommandHook.showPlacesOrganizer("AllBookmarks")),
  ]);
};

// The groups with their own colour (a dot, hollow for a saved one) and how many tabs they hold (entry `menu`).
const tabGroupRows = () => {
  const row = (label, color, count, act) => ({ ...cmd("", label || "Unnamed group", act), dot: color, key: String(count) });
  const open = win.gBrowser.getAllTabGroups().map((g) => row(g.label, g.color, g.tabs.length, () => {
    g.collapsed = false;
    win.gBrowser.selectedTab = g.tabs[0];
  }));
  const saved = win.SessionStore.getSavedTabGroups().map((g) => ({
    ...row(g.name, g.color, g.tabs.length, () => win.SessionStore.openSavedTabGroup(g.id, win)), hollow: true,
  }));
  const rows = join(group("OPEN", open), group("SAVED", saved));
  return rows.length ? rows : [none("No tab groups")];
};

// Firefox fills these two menus of the (hidden) menu bar itself: the developer tools and the help items.
const popupRows = async (popup) => {
  if (!popup) return [];
  // The developer tools add their items on this event.
  popup.dispatchEvent(new win.Event("popupshowing", { bubbles: true }));
  await translated(popup);
  return collect(popup);
};

const moreRows = () => [
  cap("NEW", cmd("add", "New Tab", () => win.BrowserCommands.openTab(), "key_newNavigatorTab")),
  cmd("open_in_new", "New Window", () => win.OpenBrowserWindow(), "key_newNavigator"),
  cmd("visibility_off", "New Private Window", () => win.OpenBrowserWindow({ private: true }), "key_privatebrowsing"),
  SEP,
  cap("BROWSER", cmd("download", "Downloads", () => win.BrowserCommands.downloadsUI(), "key_openDownloads")),
  cmd("extension", "Extensions and Themes", () => win.BrowserAddonUI.openAddonsMgr(), "key_openAddons"),
  cmd("settings", "Settings", () => win.openPreferences()),
  sub("build", "More Tools", () => popupRows(doc.getElementById("menuWebDeveloperPopup"))),
  sub("help", "Help and Report", () => { win.buildHelpMenu(); return popupRows(doc.getElementById("menu_HelpPopup")); }),
];

const zoomRow = () => {
  const zoom = (icon, label, act, text) => ({ icon, label, act, text, stay: true });
  return { kind: "zoom", items: [
    zoom("remove", "Zoom out", () => win.FullZoom.reduce()),
    zoom("", "Reset zoom", () => win.FullZoom.reset(), zoomText()),
    zoom("add", "Zoom in", () => win.FullZoom.enlarge()),
  ] };
};

const appRows = () => [
  cap("LIBRARY", sub("history", "History", historyRows)),
  sub("bookmarks", "Bookmarks", bookmarkRows),
  sub("tab_group", "Tab groups", tabGroupRows),
  cmd("key", "Passwords", () => win.LoginHelper.openPasswordManager(win, { entryPoint: "Mainmenu" })),
  SEP,
  cap("PAGE", cmd("search", "Find in Page…", () => win.goDoCommand("cmd_find"), "key_find")),
  cmd("print", "Print…", () => win.goDoCommand("cmd_print"), "printKb"),
  cmd("save", "Save Page As…", () => win.saveBrowser(win.gBrowser.selectedBrowser), "key_savePage"),
  zoomRow(),
  cmd("fullscreen", "Full Screen", () => win.BrowserCommands.fullScreen(), "key_enterFullScreen"),
  SEP,
  cap("BROWSER", sub("more_horiz", "More", moreRows)),
  SEP,
  { ...cmd("logout", "Quit", () => win.goDoCommand("cmd_quitApplication"), "key_quitApplication"), danger: true },
];

const appMenu = (button) => {
  closeAll();
  return openCard(appRows(), { anchor: button }, null);
};

// The bookmarks tree's menu (entry `menu`, research menu.md round 12), opened by the rail on a right click. The frequent
// rows are on the first card, the rest of Firefox's bookmark commands under More. The commands are Firefox's own: its
// dialogs, its `PlacesController` for the clipboard (the library window reads what is cut here) and its transactions.
const bookmarkMenu = async (guid, x, y) => {
  closeAll();
  const { PlacesUtils } = ChromeUtils.importESModule("resource://gre/modules/PlacesUtils.sys.mjs");
  const { PlacesUIUtils } = ChromeUtils.importESModule("moz-src:///browser/components/places/PlacesUIUtils.sys.mjs");
  const { PlacesTransactions } = ChromeUtils.importESModule("resource://gre/modules/PlacesTransactions.sys.mjs");
  const item = await PlacesUtils.bookmarks.fetch(guid);
  if (!item) return;
  const isFolder = item.type === PlacesUtils.bookmarks.TYPE_FOLDER;
  // The toolbar, menu and other roots cannot be renamed, moved or deleted.
  const isRoot = item.parentGuid === PlacesUtils.bookmarks.rootGuid;
  // Firefox's commands take a node of a result, not a bookmark record.
  const result = PlacesUtils.getFolderContents(isRoot ? guid : item.parentGuid);
  let node;
  if (isRoot) node = result.root;
  else {
    const parent = result.root;
    for (let i = 0; i < parent.childCount && !node; i++) if (parent.getChild(i).bookmarkGuid === guid) node = parent.getChild(i);
  }
  if (!node) return;
  // Where a new or pasted row goes: into a folder, or right after a page.
  const into = () => new win.PlacesInsertionPoint({
    parentGuid: isFolder ? guid : item.parentGuid,
    index: isFolder ? PlacesUtils.bookmarks.DEFAULT_INDEX : item.index + 1,
  });
  const controller = new win.PlacesController({
    ownerWindow: win, selectedNode: node, selectedNodes: [node], removableSelectionRanges: [[node]],
    get insertionPoint() { return into(); },
    result, hasSelection: true, toggleCutNode() {}, selectItems() {},
  });
  const off = (row, disabled) => ({ ...row, disabled });
  const run = (promise) => Promise.resolve(promise).catch((e) => Cu.reportError("lomo-chrome: menus.js: " + e));
  const open = (where, params) => () => win.openTrustedLinkIn(node.uri, where, params);
  const add = (type) => () => run(PlacesUIUtils.showBookmarkDialog({ action: "add", type, defaultInsertionPoint: into() }, win));
  const edit = () => run(PlacesUIUtils.showBookmarkDialog({ action: "edit", type: isFolder ? "folder" : "bookmark", node }, win));
  const news = () => [cmd("bookmark_add", "New Bookmark…", add("bookmark")), cmd("create_new_folder", "New Folder…", add("folder"))];
  const containers = () => {
    const { ContextualIdentityService } = ChromeUtils.importESModule("resource://gre/modules/ContextualIdentityService.sys.mjs");
    return ContextualIdentityService.getPublicIdentities().map((c) => cmd("tab_group",
      ContextualIdentityService.getUserContextLabel(c.userContextId), open("tab", { userContextId: c.userContextId })));
  };
  const more = () => {
    const clip = [
      off(cmd("content_cut", "Cut", () => run(controller.cut())), isRoot),
      cmd("content_copy", "Copy", () => run(controller.copy())),
      off(cmd("content_paste", "Paste", () => run(controller.paste())), !controller.isCommandEnabled("cmd_paste")),
    ];
    const manage = cmd("bookmarks", "Manage Bookmarks", () => win.PlacesCommandHook.showPlacesOrganizer("AllBookmarks"));
    if (isFolder) {
      const sort = cmd("sort_by_alpha", "Sort by Name", () => run(PlacesTransactions.SortByName(guid).transact()));
      return join([...clip, sort], [manage]);
    }
    const tabs = Services.prefs.getBoolPref("privacy.userContext.enabled", false)
      ? [sub("tab_group", "Open in Container Tab", containers)] : [];
    return join(group("OPEN", [cmd("open_in_browser", "Open", open("current")), ...tabs]), group("EDIT", clip), group("NEW", news()), [manage]);
  };
  const del = { ...cmd("delete", "Delete", () => run(PlacesTransactions.Remove(guid).transact())), danger: true };
  const rows = isFolder
    ? join(
      group("OPEN", [off(cmd("tab", "Open All in Tabs", () => PlacesUIUtils.openMultipleLinksInTabs(node, {}, { ownerWindow: win })),
        !PlacesUtils.getURLsForContainerNode(node).length)]),
      group("NEW", news()), isRoot ? [] : group("EDIT", [cmd("edit", "Edit Folder…", edit)]))
    : join(
      group("OPEN", [cmd("tab", "Open in New Tab", open("tab")), cmd("open_in_new", "Open in New Window", open("window")),
        cmd("visibility_off", "Open in Private Window", open("window", { private: true }))]),
      group("EDIT", [cmd("edit", "Edit Bookmark…", edit), cmd("link", "Copy Link", () =>
        Cc["@mozilla.org/widget/clipboardhelper;1"].getService(Ci.nsIClipboardHelper).copyString(node.uri))]));
  openCard(join(rows, [sub("more_horiz", "More", more)], isRoot ? [] : [del]), { x, y }, null);
};

win.lomoMenus = {
  appMenu,
  bookmarkMenu,
  dispose() {
    for (const u of undo) u();
    doc.removeEventListener("contextmenu", onContext, true);
    closeAll();
    delete win.lomoMenus;
  },
};
return true;
})
