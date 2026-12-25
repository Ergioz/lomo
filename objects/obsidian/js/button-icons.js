// Shared by the theme hooks: tags text action buttons with the Material Symbols glyph of their action (`data-lomo-icon`), stacks long settings, and watches a document for new ones.
//
// Concatenated in front of `starter-theme.js` and `vault-theme.js` by `objects/obsidian/nix/system.nix`, so the three share one
// label map. Matching is by the English label (other languages stay text buttons); the label survives as tooltip and `aria-label`.
// `objects/lomo-ctl/rs/src/targets/obsidian_notch.css` draws the glyph and sizes the button (32x32).
var lomoButtonIcons = {
  "Create": "add", "Open": "folder_open", "Browse": "folder_open", "Sign in": "login",
  "Set up": "settings", "Visit": "open_in_new", "Join": "group_add",
};
// Settings window: the same label can mean something else there.
var lomoSettingsIcons = {
  "Check for updates": "update", "Download": "download", "Relaunch": "restart_alt", "Log in": "login",
  "Sign up": "person_add", "Activate": "key", "Purchase": "shopping_cart", "Manage": "tune",
  "Choose": "folder_open", "Rebuild": "build", "Turn on and reload": "power_settings_new",
  "Browse": "travel_explore", "View": "visibility", "Clear": "delete_sweep", "Open": "folder_open",
};
var lomoTagButtons = (doc) => {
  doc.querySelectorAll(".setting-item-control button:not([data-lomo-icon])").forEach((button) => {
    const label = button.textContent.trim();
    const inSettings = !!button.closest(".vertical-tab-content");
    const glyph = (inSettings && lomoSettingsIcons[label]) || lomoButtonIcons[label];
    if (!glyph) return;
    button.dataset.lomoIcon = glyph;
    button.title = label;
    button.setAttribute("aria-label", label);
  });
};
// A setting whose description is long (plugin settings write whole paragraphs) stacks its control under the text
// (`lomo-stack`) instead of squeezing the text into a narrow column beside it.
var lomoStackLong = (doc) => {
  doc.querySelectorAll(".setting-item:not(.lomo-stack-checked)").forEach((item) => {
    const desc = item.querySelector(".setting-item-description");
    if (!desc || !item.querySelector(".setting-item-control")) return;
    item.classList.add("lomo-stack-checked");
    if (desc.textContent.length > 160) item.classList.add("lomo-stack");
  });
};
var lomoWatch = (doc) => {
  const run = () => { lomoTagButtons(doc); lomoStackLong(doc); };
  new MutationObserver(run).observe(doc.body, { childList: true, subtree: true });
  run();
};
