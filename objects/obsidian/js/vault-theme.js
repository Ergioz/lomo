// Theme hook for the vault window and its popouts (settings): tags the text action buttons with an icon glyph.
//
// Prepended (after `button-icons.js`) to `app.js` inside Obsidian's asar by `objects/obsidian/nix/system.nix`. The vault loads
// the colour snippet itself; what CSS cannot do is pick a glyph by label. The settings window is a popout whose document only
// exists while it is open and fires no event the app exposes, so a light poll looks for the documents of the vault, of the
// settings container and of the popout windows, and watches each one once.
(() => {
  const seen = new WeakSet();
  const watch = (doc) => {
    if (!doc || !doc.body || seen.has(doc)) return;
    seen.add(doc);
    lomoWatch(doc);
  };
  setInterval(() => {
    try {
      if (!window.app || !app.workspace) return;
      watch(document);
      watch(app.setting?.containerEl?.ownerDocument);
      watch(app.setting?.modalEl?.ownerDocument);
      for (const win of app.workspace.floatingSplit?.children ?? []) watch(win.win?.document);
    } catch (e) {}
  }, 500);
})();
