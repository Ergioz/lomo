#!/usr/bin/env python3
"""Drives a throwaway headless LibreWolf through Marionette in the privileged chrome context: the engine of `lomo-fox`.

Run it through the `lomo-fox` shim (it supplies python3). Never touches the real profile: the browser it starts has its own
profile under $XDG_RUNTIME_DIR/lomo-fox and its own Marionette port. See objects/librewolf/GUIDE.md.
"""
import base64, getpass, json, os, shutil, signal, socket, subprocess, sys, time
from pathlib import Path

PORT = int(os.environ.get("LOMO_FOX_PORT", "2859"))
REPO = Path(os.environ.get("LOMO_ROOT", Path.home() / "lomo"))
OBJECT = REPO / "objects/librewolf"
# The browser reads one flat `chrome/`; the object keeps its files by type. Same rule as nix/module.nix (keep in step).
CHROME_PARTS = ("css", "js", "data")
NOT_CHROME = {"lomo-chrome.cfg", "chrome-checks.json"}
STATE = Path(os.environ.get("XDG_RUNTIME_DIR", "/tmp")) / "lomo-fox"
HOME = STATE / "home"  # the sandbox HOME: `lomo-ctl theme apply` renders the token file into its profile
PROFILE = HOME / ".librewolf/default"
# This machine's host and its flake, by the rules of objects/session/sh/lib and core/sh/lib/flake.sh (keep in step): LOMO_HOST or
# the hostname when it is a Host Profile, else laptop; built from the checkout if kept there, else from the private flake.
PRIVATE = Path(os.environ.get("LOMO_PRIVATE", Path.home() / "lomo-private"))


def host_profile(root, name):
    return (root / name / "default.nix").is_file()


HOST = os.environ.get("LOMO_HOST") or socket.gethostname()
if not (host_profile(REPO / "objects/system/nix/hosts", HOST) or host_profile(PRIVATE / "hosts", HOST)):
    HOST = "laptop"
if not host_profile(REPO / "objects/system/nix/hosts", HOST) and host_profile(PRIVATE / "hosts", HOST):
    HOST_FLAKE, HOST_OPTS = PRIVATE, ("--override-input", "lomo", f"git+file://{REPO}")
else:
    HOST_FLAKE, HOST_OPTS = REPO, ()
HOST_ATTR = f"nixosConfigurations.{HOST}.config.home-manager.users.{getpass.getuser()}.programs.librewolf"


class Marionette:
    """Minimal Marionette client: length-prefixed JSON over TCP, chrome context by default."""

    def __init__(self):
        self.sock = socket.create_connection(("127.0.0.1", PORT), timeout=60)
        self.n = 0
        self._recv()
        self.cmd("WebDriver:NewSession", {"capabilities": {}})
        self.cmd("Marionette:SetContext", {"value": "chrome"})

    def _recv(self):
        head = b""
        while not head.endswith(b":"):
            head += self.sock.recv(1)
        size, data = int(head[:-1]), b""
        while len(data) < size:
            data += self.sock.recv(size - len(data))
        return json.loads(data)

    def cmd(self, name, params=None):
        self.n += 1
        body = json.dumps([0, self.n, name, params or {}]).encode()
        self.sock.sendall(str(len(body)).encode() + b":" + body)
        reply = self._recv()
        if reply[2]:
            raise SystemExit(f"lomo-fox: {reply[2].get('error')}: {reply[2].get('message')}")
        return reply[3]

    def js(self, script, args=None):
        return self.cmd("WebDriver:ExecuteScript", {"script": script, "args": args or []})["value"]


def running():
    pid = STATE / "pid"
    if not pid.exists():
        return False
    try:
        os.kill(int(pid.read_text()), 0)
        return True
    except (OSError, ValueError):
        return False


def connect():
    if not running():
        raise SystemExit("lomo-fox: no browser running (lomo-fox start)")
    return Marionette()


def sh(*cmd):
    return subprocess.run(cmd, check=True, capture_output=True, text=True).stdout.strip()


def browser(full):
    """The LibreWolf the module deploys: Home Manager's final package with the policy-installed extensions (`--full`), or the
    module's own package (same 161.0 build with the `lomo-chrome.cfg` AutoConfig, no extensions, nothing fetched). Rebuilt on
    every start so an edit of the module or of the cfg is what runs; `nix build` is instant when nothing changed."""
    override = os.environ.get("LOMO_FOX_BIN")
    if override:
        return override
    attr = f"{HOST_ATTR}.finalPackage" if full else f"{HOST_ATTR}.package"
    out = sh("nix", "build", f"{HOST_FLAKE}#{attr}", *HOST_OPTS, "--no-link", "--print-out-paths")
    return out.splitlines()[-1] + "/bin/librewolf"


def declared_prefs():
    """The prefs the module declares, so the sandbox has the layout the real profile will have."""
    return json.loads(sh("nix", "eval", "--json", f"{HOST_FLAKE}#{HOST_ATTR}.profiles.default.settings", *HOST_OPTS))


def lomo_ctl():
    """The lomo-ctl of this checkout (the installed one may predate the LibreWolf target)."""
    return sh("nix", "build", f"{REPO}#lomo-ctl", "--no-link", "--print-out-paths").splitlines()[-1] + "/bin/lomo-ctl"


def render_tokens(home, palette, mode):
    """Run `theme apply` with HOME pointing at the sandbox so the LibreWolf target writes its `lomo-colors.css` there."""
    env = {k: v for k, v in os.environ.items() if k not in ("LD_LIBRARY_PATH", "XDG_CONFIG_HOME", "XDG_CACHE_HOME", "XDG_DATA_HOME", "LOMO_PALETTE_DIR")}
    env["HOME"] = str(home)
    # The palettes name their wallpaper under `~/Pictures/Walls`, which the module fills on a real machine.
    walls = home / "Pictures/Walls"
    if not walls.exists():
        walls.parent.mkdir(parents=True, exist_ok=True)
        walls.symlink_to(REPO / "home/assets/wallpapers")
    subprocess.run([lomo_ctl(), "theme", "apply", palette, mode, "--dir", str(REPO / "objects/theme/data/palettes"), "--skip-reloads"],
                   env=env, check=True, capture_output=True, text=True)


def niri(*args, json_out=False):
    """`niri msg` (optionally as JSON). A popup is only drawn in a real window, so --window needs the compositor."""
    cmd = ["niri", "msg"] + (["-j"] if json_out else []) + list(args)
    res = subprocess.run(cmd, capture_output=True, text=True)
    if res.returncode:
        raise SystemExit(f"lomo-fox: {' '.join(cmd)} failed: {res.stderr.strip()}")
    return json.loads(res.stdout) if json_out else res.stdout


# Set by `lomo-headless`: the compositor is a throwaway one, so a real window borrows no screen and Niri is not asked.
HEADLESS = os.environ.get("LOMO_HEADLESS") == "1"


def go_to_empty_workspace():
    """Focus an empty workspace of the focused output (a window opens on the focused one) and remember where the user was."""
    if HEADLESS:
        (STATE / "workspace").write_text("headless 0")  # marks a real window for `grab`
        return
    spaces = niri("workspaces", json_out=True)
    here = next(w for w in spaces if w["is_focused"])
    empty = [w for w in spaces if w["output"] == here["output"] and w["active_window_id"] is None]
    if not empty:
        raise SystemExit("lomo-fox: no empty workspace on the focused output; open one (an empty workspace) and retry")
    (STATE / "workspace").write_text(f"{here['output']} {here['idx']}")
    if here not in empty:  # already on an empty one: stay, otherwise borrow the lowest
        niri("action", "focus-workspace", str(min(empty, key=lambda w: w["idx"])["idx"]))


def back_to_workspace():
    saved = STATE / "workspace"
    if saved.exists():
        _output, idx = saved.read_text().split()
        saved.unlink()
        if HEADLESS:
            return
        subprocess.run(["niri", "msg", "action", "focus-workspace", idx], capture_output=True)


def cmd_start(args):
    """Start the throwaway browser. Headless by default; `--window` shows a real window on an empty Niri workspace (popups
    are only drawn there, see `grab`) and `stop` closes it and returns to the workspace you were on."""
    if running():
        raise SystemExit("lomo-fox: already running (lomo-fox stop first)")
    STATE.mkdir(parents=True, exist_ok=True)
    chrome, full, legacy, size, palette, mode, window = None, False, False, "1366x768", "scuro-1", "dark", False
    it = iter(args)
    for a in it:
        if a == "--window":
            window = True
        elif a == "--chrome":
            chrome = Path(next(it)).resolve()
        elif a == "--size":
            size = next(it)
        elif a == "--full":
            full = True
        elif a == "--legacy":
            legacy = True
        elif a == "--palette":
            palette = next(it)
        elif a == "--mode":
            mode = next(it)
        else:
            raise SystemExit(f"lomo-fox start: unknown option {a}")
    binary = browser(full)
    shutil.rmtree(HOME, ignore_errors=True)
    PROFILE.mkdir(parents=True)
    prefs = declared_prefs()
    prefs.update({
        "marionette.port": PORT,
        "browser.shell.checkDefaultBrowser": False,
        "datareporting.policy.dataSubmissionEnabled": False,
        "app.update.auto": False,
        "browser.startup.page": 0,
        "browser.startup.homepage": "about:blank",
        "browser.aboutwelcome.enabled": False,
        "ui.systemUsesDarkTheme": 1 if mode == "dark" else 0,  # what GTK's color-scheme sets on the real machine
    })
    # `chrome/` is a real directory like the deployed one: a link per stylesheet (the object's css/js/data files, or --chrome DIR's) plus the
    # generated `lomo-colors.css`. `lomo-chrome.cfg` in the package watches it and hot-reloads.
    (PROFILE / "chrome").mkdir()
    if chrome:
        sheets = sorted(chrome.iterdir())
    else:
        sheets = sorted(f for part in CHROME_PARTS for f in (OBJECT / part).iterdir() if f.name not in NOT_CHROME)
    for sheet in sheets:
        (PROFILE / "chrome" / sheet.name).symlink_to(sheet)
    render_tokens(HOME, palette, mode)
    if legacy:  # Firefox's own load at startup, the only route that reaches websites (userContent.css)
        prefs["toolkit.legacyUserProfileCustomizations.stylesheets"] = True
    (PROFILE / "user.js").write_text("".join(f"user_pref({json.dumps(k)}, {json.dumps(v)});\n" for k, v in prefs.items()))
    env = {k: v for k, v in os.environ.items() if k != "LD_LIBRARY_PATH"}
    env.update(MOZ_REMOTE_ALLOW_SYSTEM_ACCESS="1")
    if window:
        go_to_empty_workspace()
        env["MOZ_ENABLE_WAYLAND"] = "1"
    else:
        env["MOZ_HEADLESS"] = "1"
    log = open(STATE / "log", "w")
    proc = subprocess.Popen([binary, "--marionette", "--no-remote", "--profile", str(PROFILE), "about:blank"],
                            env=env, stdout=log, stderr=log, start_new_session=True)
    (STATE / "pid").write_text(str(proc.pid))
    for _ in range(80):
        try:
            socket.create_connection(("127.0.0.1", PORT), timeout=1).close()
            break
        except OSError:
            time.sleep(0.25)
    else:
        if window:
            back_to_workspace()
        raise SystemExit(f"lomo-fox: no Marionette after 20s, see {STATE / 'log'}")
    m = Marionette()
    if not window:  # a real window keeps the size Niri gives it
        w, h = size.split("x")
        m.cmd("WebDriver:SetWindowRect", {"width": int(w), "height": int(h)})
    ready = "return document.readyState === 'complete' && !!document.getElementById('nav-bar')"
    for _ in range(40):
        if m.js(ready):
            break
        time.sleep(0.25)
    if window and HEADLESS:  # the headless compositor opens windows fullscreen, where the layout rules are off
        m.js("window.fullScreen = false")
        for _ in range(20):
            if not m.js("return document.documentElement.hasAttribute('inFullscreen')"):
                break
            time.sleep(0.25)
    print(f"lomo-fox: up, {m.js('return Services.appinfo.name + \" \" + Services.appinfo.version')}, profile {PROFILE}")


def cmd_stop(_):
    if running():
        pid = int((STATE / "pid").read_text())
        os.killpg(pid, signal.SIGTERM)
        for _ in range(40):
            if not running():
                break
            time.sleep(0.25)
        else:
            os.killpg(pid, signal.SIGKILL)
    (STATE / "pid").unlink(missing_ok=True)
    back_to_workspace()
    print("lomo-fox: stopped")


def cmd_grab(args):
    """Screenshot of the whole output with `grim`, popups included (headless `snap` cannot draw them): `grab <out.png>`.
    Needs `start --window`; wait a moment after opening a popup, it animates in."""
    if not (STATE / "workspace").exists():
        raise SystemExit("lomo-fox grab: the browser is not in a real window (lomo-fox start --window)")
    time.sleep(0.7)
    output = [] if HEADLESS else ["-o", niri("focused-output", json_out=True)["name"]]
    subprocess.run(["grim", *output, args[0]], check=True)
    print(args[0])


def cmd_status(_):
    if not running():
        print("lomo-fox: not running")
        return
    m = connect()
    print(m.js("return [Services.appinfo.name, Services.appinfo.version, window.innerWidth + 'x' + window.innerHeight].join(' ')"))


def cmd_eval(args):
    """Run chrome JS (a function body; use `return`) and print the result as JSON; `--content` runs it in the page instead."""
    content = args[:1] == ["--content"]
    m = connect()
    if content:
        m.cmd("Marionette:SetContext", {"value": "content"})
    script = " ".join(args[content:])
    if "await " in script:  # the body may `await`: run it as an async function and hand back its result
        wrapped = f"const done = arguments[arguments.length - 1]; (async () => {{ {script} }})().then(done, e => done('error: ' + e));"
        result = m.cmd("WebDriver:ExecuteAsyncScript", {"script": wrapped, "args": []})["value"]
    else:
        result = m.js(script)
    print(json.dumps(result, indent=2, ensure_ascii=False))


TREE_JS = """
const [root, depth] = arguments; const out = [];
const walk = (e, d) => { for (const c of e.children) {
  const r = c.getBoundingClientRect(); const shown = r.width > 0 && r.height > 0;
  if (shown) {
    const cls = typeof c.className === 'string' && c.className ? '.' + c.className.trim().split(/\\s+/).slice(0, 2).join('.') : '';
    out.push('  '.repeat(d) + c.localName + (c.id ? '#' + c.id : '') + cls + `  ${Math.round(r.x)},${Math.round(r.y)} ${Math.round(r.width)}x${Math.round(r.height)}`);
  }
  if (d + 1 < depth && (shown || c.localName === 'toolbarbutton' ) ) walk(c, d + 1);
} };
const el = document.querySelector(root); if (!el) return 'no match: ' + root; walk(el, 0); return out.join('\\n');
"""


def cmd_dom(args):
    """Geometry tree of the visible chrome: `dom [selector] [depth]` (default #main-window, depth 4)."""
    sel = args[0] if args else "#main-window"
    depth = int(args[1]) if len(args) > 1 else 4
    print(connect().js(TREE_JS, [sel, depth]))


def cmd_style(args):
    """Computed style: `style <selector> <prop>...` (no props: the usual surface ones)."""
    sel, props = args[0], args[1:] or ["display", "background-color", "color", "border-radius", "font-size", "padding"]
    res = connect().js("""const [s, p] = arguments; const e = document.querySelector(s); if (!e) return null;
        const cs = getComputedStyle(e); return Object.fromEntries(p.map(k => [k, cs.getPropertyValue(k)]));""", [sel, props])
    if res is None:
        raise SystemExit(f"lomo-fox: no match: {sel}")
    for k, v in res.items():
        print(f"{k}: {v}")


def cmd_snap(args):
    """Screenshot of the whole browser window, or of one chrome element: `snap <out.png> [selector]`."""
    out = Path(args[0])
    m = connect()
    params = {"full": False}
    if len(args) > 1:
        found = m.cmd("WebDriver:FindElement", {"using": "css selector", "value": args[1]})
        params["id"] = found["value"]["element-6066-11e4-a52e-4f735466cecf"]
    out.write_bytes(base64.b64decode(m.cmd("WebDriver:TakeScreenshot", params)["value"]))
    print(out)


SHEETS = STATE / "sheets.json"


def cmd_css(args):
    """Register author sheets live, like userChrome.css but without a restart: `css <file.css>...` or `css reload`."""
    files = [str(Path(a).resolve()) for a in args if a != "reload"]
    if args == ["reload"]:
        files = json.loads(SHEETS.read_text()) if SHEETS.exists() else []
    m = connect()
    res = m.js("""const [files, old] = arguments;
      const svc = Cc['@mozilla.org/content/style-sheet-service;1'].getService(Ci.nsIStyleSheetService);
      for (const f of old) { const u = Services.io.newURI('file://' + f); if (svc.sheetRegistered(u, svc.USER_SHEET)) svc.unregisterSheet(u, svc.USER_SHEET); }
      for (const f of files) svc.loadAndRegisterSheet(Services.io.newURI('file://' + f), svc.USER_SHEET);
      return files.length;""", [files, json.loads(SHEETS.read_text()) if SHEETS.exists() else []])
    SHEETS.write_text(json.dumps(files))
    print(f"lomo-fox: {res} sheet(s) registered")


def cmd_hover(args):
    """Move the pointer onto a chrome element or to window coordinates: `hover <selector>` or `hover <x> <y>` (then `snap`)."""
    m = connect()
    if len(args) == 2 and args[0].lstrip("-").isdigit():
        x, y = int(args[0]), int(args[1])
    else:
        r = m.js("const e = document.querySelector(arguments[0]); if (!e) return null; const b = e.getBoundingClientRect();"
                 " return [b.x + b.width / 2, b.y + b.height / 2];", [args[0]])
        if r is None:
            raise SystemExit(f"lomo-fox: no match: {args[0]}")
        x, y = int(r[0]), int(r[1])
    m.cmd("WebDriver:PerformActions", {"actions": [{"type": "pointer", "id": "mouse", "parameters": {"pointerType": "mouse"},
          "actions": [{"type": "pointerMove", "x": x, "y": y, "origin": "viewport", "duration": 100}]}]})
    time.sleep(0.8)  # transitions and hover delays settle
    print(f"lomo-fox: pointer at {x},{y}")


def cmd_click(args):
    """Click at window coordinates: `click <x> <y> [right]` (a real pointer event, so a right click opens the page context menu)."""
    if len(args) < 2:
        raise SystemExit("usage: lomo-fox click <x> <y> [right]")
    m = connect()
    x, y, button = int(args[0]), int(args[1]), (2 if "right" in args[2:] else 0)
    m.cmd("WebDriver:PerformActions", {"actions": [{"type": "pointer", "id": "mouse", "parameters": {"pointerType": "mouse"},
          "actions": [{"type": "pointerMove", "x": x, "y": y, "origin": "viewport", "duration": 50},
                      {"type": "pointerDown", "button": button}, {"type": "pointerUp", "button": button}]}]})
    time.sleep(0.8)
    print(f"lomo-fox: {'right ' if button else ''}click at {x},{y}")


def cmd_open(args):
    """Open a URL in the current tab and wait for it: `open <url>` (about:preferences, https://...)."""
    m = connect()
    m.cmd("Marionette:SetContext", {"value": "content"})
    m.cmd("WebDriver:Navigate", {"url": args[0]})
    print(f"lomo-fox: opened {args[0]}")


CHECK_JS = """
const checks = arguments[0]; const out = [];
for (const c of checks) {
  // `host >>> inner` looks inside the shadow root of `host`.
  const find = (sel) => { const [host, inner] = sel.split(" >>> "); const h = document.querySelector(host); return inner ? (h && h.shadowRoot ? h.shadowRoot.querySelector(inner) : null) : h; };
  const e = find(c.sel); const want = c.exists !== false; const fails = [];
  if (!!e !== want) fails.push(want ? 'missing' : 'should not exist');
  if (e) {
    const cs = getComputedStyle(e), r = e.getBoundingClientRect();
    for (const [k, v] of Object.entries(c.style || {})) if (cs.getPropertyValue(k) !== v) fails.push(`${k}: ${cs.getPropertyValue(k)} != ${v}`);
    for (const [k, v] of Object.entries(c.rect || {})) if (Math.round(r[k]) !== v) fails.push(`${k}: ${Math.round(r[k])} != ${v}`);
    if (c.visible !== undefined && (r.width > 0 && r.height > 0) !== c.visible) fails.push('visible: ' + !c.visible);
    if (c.children !== undefined && e.children.length !== c.children) fails.push(`children: ${e.children.length} != ${c.children}`);
    // `tokens`: {prop: "--n-token"} compares a computed style with what the generated token resolves to.
    for (const [k, token] of Object.entries(c.tokens || {})) {
      const probe = document.createElement('div'); probe.style.setProperty(k, `var(${token})`); document.documentElement.appendChild(probe);
      const want = getComputedStyle(probe).getPropertyValue(k); probe.remove();
      if (!want || cs.getPropertyValue(k) !== want) fails.push(`${k}: ${cs.getPropertyValue(k)} is not ${token} (${want || 'token missing'})`);
    }
  }
  out.push([c.name || c.sel, fails]);
}
return out;
"""


def cmd_check(args):
    """Assertions on the live chrome from a JSON list of {sel, exists, visible, children, style:{}, tokens:{}, rect:{}}: exit 1 on any failure."""
    checks = json.loads(Path(args[0]).read_text())
    bad = 0
    for name, fails in connect().js(CHECK_JS, [checks]):
        print(("FAIL " if fails else "ok   ") + name + (": " + "; ".join(fails) if fails else ""))
        bad += bool(fails)
    if bad:
        raise SystemExit(f"lomo-fox: {bad} check(s) failed")


SELECTORS_JS = """
const [text] = arguments; const sheet = new CSSStyleSheet(); sheet.replaceSync(text); const orphans = []; const seen = new Set();
const visit = (rules) => { for (const r of rules) {
  if (r.cssRules && !r.selectorText) visit(r.cssRules);
  if (!r.selectorText) continue;
  for (let s of r.selectorText.split(/,(?![^(]*\\))/)) { s = s.trim();
    const bare = s.replace(/::?[a-zA-Z-]+(\\([^)]*\\))?/g, '').replace(/\\[[^\\]]*\\]/g, '').replace(/\\s*[>+~]\\s*$/, '').trim() || '*';
    if (seen.has(bare)) continue; seen.add(bare);
    try { if (!document.querySelector(bare)) orphans.push(s); } catch (e) { orphans.push(s + '  (invalid)'); } } } };
visit(sheet.cssRules); return [seen.size, orphans];
"""


def cmd_selectors(args):
    """Selectors of a CSS file that match nothing in the live chrome (pseudo-classes ignored): `selectors <file.css>`."""
    total, orphans = connect().js(SELECTORS_JS, [Path(args[0]).read_text()])
    for o in orphans:
        print("orphan:", o)
    print(f"lomo-fox: {total} selector(s), {len(orphans)} without a match")
    if orphans:
        raise SystemExit(1)


COMMANDS = {f[4:]: fn for f, fn in globals().items() if f.startswith("cmd_")}


def main():
    if len(sys.argv) < 2 or sys.argv[1] not in COMMANDS:
        print("usage: lomo-fox {" + "|".join(COMMANDS) + "} ...  (objects/librewolf/GUIDE.md)", file=sys.stderr)
        sys.exit(2)
    COMMANDS[sys.argv[1]](sys.argv[2:])


main()
