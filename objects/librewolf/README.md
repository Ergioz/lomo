# librewolf

The restyled LibreWolf in the notch kit. Where we are and what comes next: `.scratch/librewolf/map.md`. How the browser is driven and its structure: `objects/librewolf/GUIDE.md`.

## Commands (`lomo librewolf <verb>`)

| Verb | Does |
| --- | --- |
| `check` | The headless smoke run (chrome checks, bar, JS menus, hot reload, rail). Cached while nothing it covers changes; `--force` runs it again. |
| `start [options]` / `stop` | The throwaway sandbox browser; never the real profile. |
| `loop` | After an edit: start the sandbox if needed, run the chrome checks. |
| `see <out.png> [selector]` | Screenshot of the sandbox; then read the PNG. |
| `popup <out.png> [js]` | A popup in a real window. **Moves your screen** to an empty Niri workspace for seconds; the `screen` hazard stops the browser afterwards, also on failure. |

## Limits

- The browser reads one flat `chrome/` by file name, so the files of `css/`, `js/` and `data/` are linked one by one into the profile (`nix/module.nix`; `lomo-chrome.cfg` and `chrome-checks.json` are not linked). A file name used in two parts fails the build. The real profile's `chrome/` is a Live Link into these folders, so a move needs a `switch`.
- The token target `objects/lomo-ctl/rs/src/targets/librewolf.rs` and the mock `objects/uigallery/qml/UiKitBrowserMock.qml` are shared files this object only touches.
