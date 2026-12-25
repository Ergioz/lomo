// Theme hook for Obsidian's vault picker and help windows: injects the live lomo colour snippet and tags the text action buttons with an icon glyph.
//
// Prepended (after `button-icons.js`) to `starter.js` and `help.js` inside Obsidian's asar by `objects/obsidian/nix/system.nix`.
// Those windows never load vault snippets and are served from `app://`, so a CSS `@import` of the snippet cannot reach
// it; the renderer has `require`, so the snippet is read from disk at every start instead.
(() => {
  try {
    const style = document.createElement("style");
    style.textContent = require("original-fs").readFileSync(
      process.env.HOME + "/.config/obsidian/snippets/lomo-colors.css", "utf8");
    document.head.appendChild(style);
    lomoWatch(document);
  } catch (e) {}
})();
