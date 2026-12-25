// Runner of `lomo obsidian e2e`: drives a running Obsidian over the DevTools protocol and asserts the lomo theme (computed styles, not pixels).
//
//   node e2e-run.mjs <starter|vault> <port> [<shots-dir>]
// Started by `objects/obsidian/sh/lomo-obsidian-e2e`, which owns the profile, the vault and the processes. Each check prints one PASS/FAIL line;
// the exit code is 1 when any failed. The tolerances are stated next to each check (sizes are exact, geometry is within half a pixel).
import fs from "node:fs";

const [, , mode, port, shotsDir] = process.argv;
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
let failed = 0;
const check = (name, ok, detail = "") => {
  if (!ok) failed += 1;
  console.log(`${ok ? "PASS" : "FAIL"}  [${mode}] ${name}${ok ? "" : `  -> ${detail}`}`);
};

async function targets() {
  return (await fetch(`http://127.0.0.1:${port}/json`)).json();
}

class Page {
  constructor(target) { this.target = target; this.id = 0; this.pending = new Map(); }
  async open() {
    this.ws = new WebSocket(this.target.webSocketDebuggerUrl);
    await new Promise((r) => (this.ws.onopen = r));
    this.ws.onmessage = (e) => {
      const m = JSON.parse(e.data);
      this.pending.get(m.id)?.(m);
      this.pending.delete(m.id);
    };
    await this.send("Emulation.setFocusEmulationEnabled", { enabled: true });
    return this;
  }
  send(method, params = {}) {
    return new Promise((resolve) => {
      const id = ++this.id;
      this.pending.set(id, resolve);
      this.ws.send(JSON.stringify({ id, method, params }));
    });
  }
  async ev(expression) {
    const r = await this.send("Runtime.evaluate", { expression, awaitPromise: true, returnByValue: true, userGesture: true });
    if (r.result?.exceptionDetails) throw new Error(JSON.stringify(r.result.exceptionDetails).slice(0, 300));
    return r.result?.result?.value;
  }
  async waitFor(expression, ms = 15000) {
    const end = Date.now() + ms;
    while (Date.now() < end) {
      try { if (await this.ev(expression)) return true; } catch { /* page not ready */ }
      await sleep(250);
    }
    return false;
  }
  async click(x, y, button = "left") {
    await this.send("Input.dispatchMouseEvent", { type: "mouseMoved", x, y });
    await this.send("Input.dispatchMouseEvent", { type: "mousePressed", x, y, button, clickCount: 1 });
    await this.send("Input.dispatchMouseEvent", { type: "mouseReleased", x, y, button, clickCount: 1 });
  }
  async escape() {
    await this.send("Input.dispatchKeyEvent", { type: "keyDown", key: "Escape", code: "Escape", windowsVirtualKeyCode: 27 });
    await this.send("Input.dispatchKeyEvent", { type: "keyUp", key: "Escape", code: "Escape", windowsVirtualKeyCode: 27 });
  }
  async shot(name) {
    if (!shotsDir) return;
    const s = await this.send("Page.captureScreenshot", { format: "png" });
    fs.writeFileSync(`${shotsDir}/e2e-${mode}-${name}.png`, Buffer.from(s.result.data, "base64"));
  }
  close() { this.ws.close(); }
}

// Expressions run in the page. `token` resolves a lomo colour token to the rgb() the browser computes.
const TOKEN = `(t) => { const p = document.createElement('div'); p.style.background = 'var(' + t + ')'; document.body.appendChild(p); const c = getComputedStyle(p).backgroundColor; p.remove(); return c; }`;
const size = `(e) => [Math.round(e.getBoundingClientRect().width), Math.round(e.getBoundingClientRect().height)].join('x')`;

async function pageByUrl(part, ms = 20000) {
  const end = Date.now() + ms;
  while (Date.now() < end) {
    const t = (await targets()).find((x) => x.type === "page" && x.url.includes(part));
    if (t) return new Page(t).open();
    await sleep(300);
  }
  throw new Error(`no page ${part}`);
}
async function pageByTitle(prefix, ms = 15000) {
  const end = Date.now() + ms;
  while (Date.now() < end) {
    const t = (await targets()).find((x) => x.type === "page" && x.title.startsWith(prefix));
    if (t) return new Page(t).open();
    await sleep(300);
  }
  throw new Error(`no window ${prefix}`);
}

async function starter() {
  const page = await pageByUrl("starter.html");
  await page.waitFor("document.querySelector('.recent-vaults-list-item')");
  await sleep(500);
  const r = await page.ev(`(() => { const tok = ${TOKEN}; return JSON.stringify({
    screen: getComputedStyle(document.querySelector('.starter-screen')).backgroundColor,
    window: tok('--n-window'),
    buttons: [...document.querySelectorAll('.setting-item-control button')].filter(b => b.dataset.lomoIcon).map(b => [b.dataset.lomoIcon, (${size})(b)]),
    row: getComputedStyle(document.querySelector('.recent-vaults-list-item')).backgroundColor,
    block: getComputedStyle(document.querySelector('.recent-vaults')).backgroundColor,
    option: (${size})(document.querySelector('.recent-vaults-list-item-option-button')),
  }); })()`);
  const v = JSON.parse(r);
  check("vault picker takes the lomo window colour", v.screen === v.window && v.window !== "rgba(0, 0, 0, 0)", `${v.screen} vs ${v.window}`);
  check("vault picker actions are icon buttons (>= 3, all 32x32)", v.buttons.length >= 3 && v.buttons.every(([, s]) => s === "32x32"), JSON.stringify(v.buttons));
  check("vault row is a control above its block", v.row !== v.block, `${v.row} == ${v.block}`);
  check("vault options button is 32x32", v.option === "32x32", v.option);
  await page.shot("picker");
  page.close();
}

async function vault() {
  const main = await pageByUrl("index.html");
  await main.waitFor("window.app && app.workspace && app.workspace.layoutReady");
  await main.ev(`(async () => { await app.workspace.getLeaf(false).openFile(app.vault.getAbstractFileByPath('Welcome.md')); app.workspace.rightSplit.collapse(); app.commands.executeCommandById('file-explorer:open'); return 1; })()`);
  await sleep(1500);

  // 1. Containers and sizes of the left sidebar
  const side = JSON.parse(await main.ev(`(() => { const tok = ${TOKEN}; const bg = (e) => getComputedStyle(e).backgroundColor; const q = (s) => document.querySelector(s); return JSON.stringify({
    profile: bg(q('.workspace-sidedock-vault-profile')),
    block: bg(q('.workspace-split.mod-left-split')),
    switcher: [bg(q('.workspace-drawer-vault-switcher')), (${size})(q('.workspace-drawer-vault-switcher'))],
    actions: [...document.querySelectorAll('.workspace-drawer-vault-actions .clickable-icon')].map(e => (${size})(e)),
    barBg: bg(q('.mod-left-split .nav-buttons-container')),
    navs: [...document.querySelectorAll('.mod-left-split .nav-action-button')].filter(e => e.offsetParent).map(e => [(${size})(e), bg(e)]),
    dashSize: getComputedStyle(q('.mod-left-split .workspace-tab-header.is-active')).backgroundSize,
    dashPos: getComputedStyle(q('.mod-left-split .workspace-tab-header.is-active')).backgroundPosition,
  }); })()`));
  check("vault profile has no common card", side.profile === "rgba(0, 0, 0, 0)", side.profile);
  check("vault switcher is a 32px control above the block", side.switcher[1].endsWith("x32") && side.switcher[0] !== side.block, JSON.stringify(side.switcher));
  check("help and settings are 32x32 controls", side.actions.length === 2 && side.actions.every((s) => s === "32x32"), JSON.stringify(side.actions));
  check("view actions have no bar behind them", side.barBg === "rgba(0, 0, 0, 0)", side.barBg);
  check("each view action is a 32x32 control above the block", side.navs.length >= 4 && side.navs.every(([s, c]) => s === "32x32" && c !== side.block), JSON.stringify(side.navs));
  check("active tab dash is a 10x2 background layer, centred", side.dashSize.startsWith("10px 2px") && side.dashPos.startsWith("50%"), `${side.dashSize} / ${side.dashPos}`);
  await main.shot("sidebar");

  // 2. Menus (DOM menus: needs nativeMenus false from the seed)
  const rect = JSON.parse(await main.ev(`(() => { const r = document.querySelector('.mod-root .workspace-tab-header.is-active').getBoundingClientRect(); return JSON.stringify([r.x + r.width / 2, r.y + r.height / 2]); })()`));
  await main.click(rect[0], rect[1], "right");
  const hasMenu = await main.waitFor("document.querySelector('.menu .menu-item')", 5000);
  check("tab context menu is a DOM menu (nativeMenus off)", hasMenu);
  if (hasMenu) {
    const m = JSON.parse(await main.ev(`(() => { const item = document.querySelector('.menu .menu-item'); const well = item.querySelector('.menu-item-icon'); return JSON.stringify({
      item: (${size})(item), well: (${size})(well), wellRadius: getComputedStyle(well).borderRadius, radius: getComputedStyle(document.querySelector('.menu')).borderRadius,
      sep: !!document.querySelector('.menu .menu-separator'), minw: Math.round(document.querySelector('.menu').getBoundingClientRect().width) }); })()`));
    check("menu rows are 30 high, wells 22x22 radius 8, card radius 14", m.item.endsWith("x30") && m.well === "22x22" && m.wellRadius === "8px" && m.radius === "14px", JSON.stringify(m));
    check("menu groups are split by a rule and the card is >= 244 wide", m.sep && m.minw >= 244, JSON.stringify(m));
    await main.shot("menu-tab");
  }
  await main.escape();
  await sleep(300);
  const frect = JSON.parse(await main.ev(`(() => { const e = [...document.querySelectorAll('.nav-file-title')].find(x => x.textContent.includes('Other')); const r = e.getBoundingClientRect(); return JSON.stringify([r.x + 30, r.y + r.height / 2]); })()`));
  await main.click(frect[0], frect[1], "right");
  if (await main.waitFor("document.querySelector('.menu .menu-item.is-warning')", 5000)) {
    const w = JSON.parse(await main.ev(`(() => { const tok = ${TOKEN}; const e = document.querySelector('.menu .menu-item.is-warning'); const probe = document.createElement('div'); probe.style.color = 'var(--n-danger)'; document.body.appendChild(probe); const c = getComputedStyle(probe).color; probe.remove(); return JSON.stringify([getComputedStyle(e).color, c]); })()`));
    check("Delete row uses the danger colour", w[0] === w[1], JSON.stringify(w));
    await main.shot("menu-file");
  } else check("file menu has a warning row", false, "no .is-warning item");
  await main.escape();

  // 3. Settings window
  await main.ev("app.setting.open(); 1");
  const set = await pageByTitle("Settings");
  await set.waitFor("document.querySelector('.vertical-tab-content .setting-item')");
  await main.ev("app.setting.openTabById('about'); 1");
  await sleep(1200);
  const s = JSON.parse(await set.ev(`(() => { const bs = [...document.querySelectorAll('.setting-item-control button')]; const knob = getComputedStyle(document.querySelector('.checkbox-container'), '::after'); return JSON.stringify({
    untagged: bs.filter(b => !b.dataset.lomoIcon && b.offsetParent).map(b => b.textContent.trim()),
    tagged: bs.filter(b => b.dataset.lomoIcon && b.offsetParent).map(b => [b.dataset.lomoIcon, (${size})(b)]),
    knob: [knob.left, knob.top, knob.width, knob.height, knob.transform],
    radius: getComputedStyle(document.querySelector('.setting-items')).borderTopLeftRadius,
    wraps: [...document.querySelectorAll('select.dropdown')].map(e => e.getBoundingClientRect().height),
  }); })()`));
  const mapped = ["Check for updates", "Open", "Log in", "Sign up", "Activate", "Purchase"];
  check("settings: action buttons with a known label became icons", !s.untagged.some((t) => mapped.includes(t)), JSON.stringify(s.untagged));
  check("settings: icon buttons are 32x32", s.tagged.length >= 4 && s.tagged.every(([, z]) => z === "32x32"), JSON.stringify(s.tagged));
  check("toggle knob sits 2px from the left and the top (no stray transform)", s.knob[0] === "2px" && s.knob[1] === "2px" && s.knob[2] === "16px" && /^(none|matrix\(1, 0, 0, 1, 0, 0\))$/.test(s.knob[4]), JSON.stringify(s.knob));
  check("settings card has rounded top corners", s.radius === "14px", s.radius);
  check("dropdowns stay one line (32 high)", s.wraps.every((h) => Math.round(h) === 32), JSON.stringify(s.wraps));
  await set.shot("settings-about");
  set.close();
  await main.ev("app.setting.close(); 1");
  main.close();
}

try {
  await (mode === "starter" ? starter() : vault());
} catch (e) {
  check("scenario ran", false, String(e.message || e));
}
process.exit(failed ? 1 : 0);
