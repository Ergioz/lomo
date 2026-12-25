// The page context menu drawn in the notch kit's menu style (hot-reloaded by `lomo-chrome.cfg`; styled by `menus.css`).
// One function expression `(function (win, cfg) { ... })`, run in every browser window; running it again replaces what it built.
// Firefox's native `contentAreaContextMenu` stays the source of truth: its own handlers decide which rows exist and which are
// disabled, and a click runs the native item's command. We only cancel the native popup (right after Firefox has filled it in) and
// open our own panel in the same spot. Submenus open on click or Right arrow, never on hover (the user's decision).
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
  "context-copyemail": "mail", "context-copyphone": "call", "context-copylink": "link",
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
  "context_reopenInContainer": "tab", "context_selectAllTabs": "select_all", "context_shareSelectedTabs": "share",
  "context_closeTab": "close", "context_closeDuplicateTabs": "close", "context_closeTabOptions": "close_fullscreen",
  "context_undoCloseTab": "undo", "context_fullscreenAutohide": "fullscreen", "context_fullscreenExit": "fullscreen_exit",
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
  label: n.label || n.getAttribute("label") || n.id,
  disabled: n.disabled || n.getAttribute("disabled") === "true",
  checked: n.getAttribute("checked") === "true",
  type: n.getAttribute("type"),
  key: n.localName === "menu" ? "" : shortcutText(n),
});

const captionFor = (row) => {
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

// One card: `rows` from `collect`. `pos` = {x, y} in screen CSS pixels, `parentRow` is set for a submenu.
const openCard = (rows, pos, onDone, level) => {
  const panel = doc.createXULElement("panel");
  panel.className = "lomo-menu";
  panel.setAttribute("noautofocus", "false");
  panel.setAttribute("consumeoutsideclicks", "never");
  const wrap = el("div", "lm-wrap");
  const card = el("div", "lm-card");
  card.tabIndex = -1;
  const fadeTop = el("div", "lm-fade lm-fade-top");
  fadeTop.append(glyph("keyboard_arrow_up"));
  const fadeBottom = el("div", "lm-fade lm-fade-bottom");
  fadeBottom.append(glyph("keyboard_arrow_down"));
  wrap.append(card, fadeTop, fadeBottom);
  panel.append(wrap);

  const actives = []; // rows that can be focused, in order
  let active = -1;
  const setActive = (i, scroll) => {
    if (actives[active]) actives[active].el.classList.remove("lm-active");
    active = i;
    if (actives[i]) {
      actives[i].el.classList.add("lm-active");
      if (scroll) actives[i].el.scrollIntoView({ block: "nearest" });
    }
  };

  let sub = null;
  const closeSub = () => { if (sub) { try { sub.hidePopup(); } catch (e) { /* closed */ } sub = null; } };

  const run = (row, rowEl) => {
    if (row.disabled) return;
    if (row.kind === "menu") {
      closeSub();
      const popupNode = row.node.menupopup || row.node.querySelector("menupopup");
      if (!popupNode) return;
      // Dynamic submenus (containers, devices) fill themselves on their own popupshowing.
      popupNode.dispatchEvent(new win.Event("popupshowing", { bubbles: true }));
      const r = rowEl.getBoundingClientRect();
      const c = card.getBoundingClientRect();
      const at = { x: win.mozInnerScreenX + c.right + 4, y: win.mozInnerScreenY + r.top - 6, flipX: win.mozInnerScreenX + c.left - 4 };
      translated(popupNode).then(() => {
        const inner = collect(popupNode);
        if (inner.length) sub = openCard(inner, at, onDone, level + 1);
      });
      return;
    }
    // A native command may need Firefox's `gContextMenu`, which dies on the native popup's hiding: run first, clean up after.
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
      if (row.kind === "icons") {
        const bar = el("div", "lm-icons");
        for (const item of row.items) {
          const b = el("div", "lm-icon");
          b.title = item.label;
          b.append(glyph(ICONS[item.id] || "circle"));
          if (item.disabled) b.classList.add("lm-disabled");
          b.addEventListener("click", () => run(item, b));
          actives.push({ el: b, row: item });
          b.addEventListener("mousemove", () => setActive(actives.findIndex((a) => a.el === b)));
          bar.append(b);
        }
        card.append(bar);
        continue;
      }
      const item = el("div", "lm-item");
      if (row.disabled) item.classList.add("lm-disabled");
      if (DANGER.has(row.id)) item.classList.add("lm-danger");
      const well = el("span", "lm-well");
      well.append(glyph(ICONS[row.id] || "circle"));
      const text = el("span", "lm-text", row.label);
      item.append(well, text);
      if (row.key) item.append(el("span", "lm-key", row.key));
      if (row.checked) item.append(glyph(row.type === "radio" ? "radio_button_checked" : "check", "lm-state"));
      if (row.kind === "menu") item.append(glyph("chevron_right", "lm-state"));
      item.addEventListener("click", () => run(row, item));
      item.addEventListener("mousemove", () => {
        const idx = actives.findIndex((a) => a.el === item);
        if (idx !== active) { setActive(idx); if (row.kind !== "menu") closeSub(); }
      });
      actives.push({ el: item, row });
      card.append(item);
    }
  };
  build();

  const move = (dir) => {
    if (!actives.length) return;
    let i = active;
    for (let n = 0; n < actives.length; n++) {
      i = (i + dir + actives.length) % actives.length;
      if (!actives[i].row.disabled) break;
    }
    setActive(i, true);
  };
  panel.addEventListener("keydown", (e) => {
    const a = actives[active];
    switch (e.key) {
      case "ArrowDown": move(1); break;
      case "ArrowUp": move(-1); break;
      case "Home": setActive(actives.findIndex((x) => !x.row.disabled), true); break;
      case "End": setActive(actives.length - 1, true); break;
      case "Enter": case " ": if (a) run(a.row, a.el); break;
      case "ArrowRight": if (a && a.row.kind === "menu") run(a.row, a.el); break;
      case "ArrowLeft": if (level > 0) panel.hidePopup(); break;
      default: return;
    }
    e.preventDefault();
    e.stopPropagation();
  });

  const updateFades = () => {
    fadeTop.classList.toggle("lm-on", card.scrollTop > 1);
    fadeBottom.classList.toggle("lm-on", card.scrollTop + card.clientHeight < card.scrollHeight - 1);
  };
  card.addEventListener("scroll", updateFades);

  panel.addEventListener("popupshown", () => {
    // Clamp into the window: never taller than the window minus 10 on each side, never across its edges.
    const top = win.mozInnerScreenY + 10;
    const left = win.mozInnerScreenX + 10;
    const maxH = win.innerHeight - 20;
    card.style.maxHeight = maxH + "px";
    const r = wrap.getBoundingClientRect();
    let x = pos.x;
    let y = pos.y;
    if (x + r.width > left + win.innerWidth - 20) x = pos.flipX !== undefined ? pos.flipX - r.width : x - r.width;
    x = Math.max(left, x);
    y = Math.min(y, top + maxH - Math.min(r.height, maxH));
    y = Math.max(top, y);
    panel.moveTo(x, y);
    updateFades();
    win.requestAnimationFrame(() => {
      wrap.classList.add("lm-in");
      card.focus();
    });
  });
  panel.addEventListener("popuphidden", (e) => {
    if (e.target !== panel) return;
    live.delete(panel);
    closeSub();
    panel.remove();
    if (onDone && level === 0) onDone();
  });

  (doc.getElementById("mainPopupSet") || doc.documentElement).append(panel);
  live.add(panel);
  panel.openPopupAtScreen(pos.x, pos.y, false);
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
      }, 0);
    });
  };
  native.addEventListener("popupshowing", onShowing);
  undo.push(() => {
    native.removeEventListener("popupshowing", onShowing);
    delete native.openPopupAtScreen;
  });
};
sources.forEach(takeOver);

win.lomoMenus = {
  dispose() {
    for (const u of undo) u();
    doc.removeEventListener("contextmenu", onContext, true);
    closeAll();
    delete win.lomoMenus;
  },
};
return true;
})
