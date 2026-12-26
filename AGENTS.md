# lomo

Declarative NixOS + Home Manager flake; each machine is a Host Profile. Everything in the user's environment lives here: system, dotfiles, scripts, fonts, wallpapers, LibreWolf. Structure and human workflow: [docs/guide.md](docs/guide.md).

Write all file contents, comments and commit messages in English. Talk to the user in their language.

## Finding things

Which file owns X, where something lives, what a file is for: run `lomo-map [area|keyword]` before grepping. It is generated from every file's header comment, so it is always current. `lomo-map --concepts` gives the chain of files behind one idea (fullscreen, window bands, theme pipeline, shell-to-daemon commands). Start every new file with a header sentence saying what it is for: that sentence is its map entry, and the gate fails without it.

## Architecture

Opt-in Feature Modules (ADR-0003): every capability is an object with a single switch `my.<name>.enable`, declared by its NixOS half (`objects/<name>/nix/system.nix`; an object with only a user half still has one) and followed by its Home Manager half (`nix/module.nix`, default `osConfig.my.<name>.enable`), so the Host Profile sets it once. The foundation is `my.system.enable` (`objects/system/nix/core.nix`); the dispatcher's is `my.core.enable` (`core/nix/`). A Host Profile (`hosts/<host>/default.nix` in `~/lomo-private`, or `objects/system/nix/hosts/<host>/default.nix` in the checkout) enables only the Feature Modules that machine needs. `my.session.liveReload` (default `true`) Live-Links `objects/` (the Quickshell root), `objects/theme/data/palettes/`, and Niri configs into `~/lomo` for zero-rebuild hot reload.

## Making a change

1. Place it with the table below. Declare every package and config here; ad-hoc `nix profile install` and hand-edited files in `~` are drift that the `desktop` never receives.
2. Run `git add -N <new-files>` (intent-to-add): flakes only see tracked files, so an untracked new file fails the build as "path does not exist", while `-N` avoids staging unrelated untracked files.
3. Verify: editing QML under `objects/` follows [CODING_STANDARDS.md](CODING_STANDARDS.md) and [docs/notch-ui-kit.md](docs/notch-ui-kit.md); run the loop in [docs/agents/verify-ui.md](docs/agents/verify-ui.md) (reload check, screenshots, key presses, gallery, lint). Before handing off run `lomo core gate` in the background and read its log until `gate: all steps passed`; steps, `--full` and `--scope` are in the same doc.
4. Hand the `switch` command to the user: `lomo session switch` (a `nixos-rebuild switch` of this machine's host, from `~/lomo-private` when the host is not in the checkout; after it, `lomo session status` says whether the shell or the daemon must be restarted). The user decides when the live system changes.

| Change | Goes in |
| --- | --- |
| Anything personal (username, git identity, timezone, locale, keyboard, the objects a generated host enables) | `local.nix` at the root, read by the flake and passed to modules as `local`; never write such a value in a module. A host made from `objects/system/data/host-template/` enables the objects `local.nix` lists |
| Hardware, battery, GPU, monitor-specific, auto-upgrade | `hosts/<host>/default.nix` in `~/lomo-private` (`objects/system/nix/hosts/<host>/` for a host kept in the checkout), plus the Feature Module toggles it enables. This checkout is public: nothing personal in it |
| New system capability (package, service, daemon) | A new object `objects/<name>/` with `nix/system.nix` declaring `my.<name>.enable` (`[nix] system = ...`, `option = ...` in its `object.toml`; the flake finds it, nothing to register), enabled per host in the Host Profile |
| Dotfile, per-app config, user package | The `nix/module.nix` of the object it belongs to (`[nix] home = ...`, it follows `my.<name>.enable`); a general user package or shell setting goes in `objects/shell/nix/module.nix` |
| Static per-app asset (LibreWolf CSS/cfg, Niri outputs) | `objects/<app>/data/` (deployed by that object's `nix/module.nix`; the Niri KDL files are `objects/niri/data/`) |
| Script | `objects/<name>/sh/` of the object it serves, or `core/sh/` (deployed to `~/.local/bin` by that object's `nix/module.nix`; see [docs/guide.md](docs/guide.md), "Extending") |
| Binary asset (font, wallpaper, JS lib) | `home/assets/` (owned by `shell`), deployed from `objects/shell/nix/module.nix` |
| Theme palette (versioned, hand-editable) | `objects/theme/data/palettes/<name>.json`, generated with `lomo-ctl theme import` |
| `lomo-ctl` Rust code | `objects/lomo-ctl/rs/` (`nix build .#lomo-ctl`; develop from the crate directory: `cd objects/lomo-ctl/rs && nix develop ../../..#lomo-ctl -c cargo test`, or `lomo lomo-ctl test`; the check set runs in `lomo core gate`) |
| `lomo-shell` QML interface | `objects/<name>/qml/` (the Quickshell config root is `objects/`, entries `objects/shell.qml`, `greeter.qml`, `UiKitGallery.qml`, `UiDb.qml`; `lomo-map notch` finds the object; imports between objects are plain relative folders and must be in `depends`; verify live reload with `lomo-reload-wait <file>` and capture visual verification via `lomo-snap`, `lomo-keys` and `lomo-gallery` (see [docs/agents/verify-ui.md](docs/agents/verify-ui.md)), wired by `objects/session/nix/system.nix`, `objects/session/nix/module.nix` and `objects/lockscreen/nix/system.nix`) |

Per-host differences are Feature Module toggles in the Host Profile (e.g., `services.upower` on `laptop`, `my.steam.enable` on `desktop`, `my.niri.outputsProfile` for the Niri monitor layout).

## Reference docs

- Styling a UI element (research, prototype, user decision, entry; the UI database `objects/uidb/`): [docs/agents/ui-database.md](docs/agents/ui-database.md). Follow it for every new element; never adopt a style without the user's choice.
- Objects (`objects/<name>/object.toml`, every tracked file has one owner) and the `lomo <object> <verb>` dispatcher: [docs/agents/objects.md](docs/agents/objects.md). `lomo` lists the objects and their verbs, `lomo <object> info` what one owns, `lomo <object> check` is the quick loop for one object, `lomo core lint` checks manifests and file ownership. Use `lomo session status|log|restart|build|switch` instead of typing `journalctl`, `systemctl --user` or `nixos-rebuild`; the UI database (`lomo uidb`: window, snap, lint, contrast) is described in the doc above.
- Adding a package, flake input or kernel change: [docs/agents/package-sources.md](docs/agents/package-sources.md) (nixpkgs / unstable / GitHub inputs, unfree allow-list).
- Auditing a notch menu (Clock, Media, Theme, Battery): [docs/agents/audit-notch.md](docs/agents/audit-notch.md).
- Touching theming, a Theme Target or any generated config: [docs/agents/theme-pipeline.md](docs/agents/theme-pipeline.md). Files it lists as generated at runtime are never declared in Nix; Home Manager would fight the generator.
- Fullscreen, layer-shell, keyboard focus, pointer or screenshot coordinates, Niri binds, window-rules, window geometry in the shell, the daemon's compositor state: [docs/agents/niri.md](docs/agents/niri.md) (what the IPC does not report, layers under fullscreen, rule precedence, coordinates).

- Touching LibreWolf (restyled in levels): [objects/librewolf/GUIDE.md](objects/librewolf/GUIDE.md) (`lomo-fox` loop, AutoConfig hot reload, what CSS can and cannot reach, structure map).

## Gotchas

- QML hot-reloads at once; the running `lomo-ctl` daemon only changes after the user's `switch`. Add fields to the daemon snapshot freely, but never rename or reshape one the shell already reads before the user has switched: the shell keeps running against the old daemon and the feature silently vanishes (journal warnings only).
- `LD_LIBRARY_PATH` (nix-ld) breaks binaries run through `nix shell`: use `env -u LD_LIBRARY_PATH nix shell ...`.
- Fonts are system-wide in `objects/system/nix/core.nix`: Google Sans Flex for text (`sans-serif`), Google Sans Code for monospace; the font files live in `home/assets/fonts`. Apps that name a font (dconf, GTK, Zed, Ghostty, qt6ct seed) use the same pair.
- The environment sets `LOMO_PALETTE_DIR` to a literal `%h/...`: pass `--dir "$LOMO_ROOT/objects/theme/data/palettes"` to `lomo-ctl theme ...` from a shell.
- `python3` and `qmlformat` are not on PATH: use `nix shell nixpkgs#qt6.qtdeclarative -c qmlformat <file>` (or `nix build .#checks.x86_64-linux.qml-lint`).
- Edit files with the Edit tool and a string that occurs once. Line-number cuts and `sed`/`perl` substitutions corrupt files (a `|`, `$` or an unbalanced `{` in the replacement, a re-applied edit); `qml-lint` and `repo-lint` catch a QML file with a pasted first line and a paragraph that repeats. To replace a long block, `replace-block <file> <start-text> <end-text> <replacement-file>` (each anchor must match exactly one line, or nothing is written).
- The Quickshell watcher ignores `touch`; `lomo-reload-wait <file>` forces and checks a reload.
- Configs that apps rewrite themselves (Claude, Vibe, qt6ct, matugen) are copied once by the `seedMutableConfigs` activation in `objects/shell/nix/module.nix` and stay writable; an existing live file is never overwritten, so editing the seed under `home/assets/seeds/` affects only new machines.
- `~/lomo-private/hosts/desktop/hardware-configuration.nix` is a placeholder. Replace it with the desktop's real `nixos-generate-config` output before its first switch.
- A pre-existing unmanaged file collides with a Home Manager file; `hm-backup` is the backup suffix.
- `LD_LIBRARY_PATH` is set system-wide to the `nix-ld` library list in `objects/system/nix/dev.nix`, and the Python venv patching lives in `objects/shell/nix/module.nix` (Fish and direnv). Keep the two in sync.
- Scripts and units reference the home directory through `%h` or `${username}`. The checkout path is defined once (`repoDir` in `flake.nix`) and reaches Nix modules as `repoRoot` and everything else (Fish, scripts, QML, Rust, Python, the user services) as `LOMO_ROOT`; the `nrs-*` aliases use it. Never write the checkout path in new code. Scripts and `lomo-ctl` keep a `~/lomo` fallback for a session started without `LOMO_ROOT`.
- `objects/` (as `~/.config/lomo-shell`), `objects/theme/data/palettes`, and Niri configs are Live-Linked into `~/.config` when `my.session.liveReload = true`: edits in the checkout apply live, but a checkout with uncommitted changes is what the `desktop` rebuilds from.
- Personal data (`~/Code`, `~/Documents`) stays outside this repo and is synced per project with Git. Secrets, API keys and tokens stay out of tracked files.
- Keep the README and `docs/guide.md` in step when directories, hosts or workflow change.

## Conduct

- Commit, push and open pull requests only when the user asks in that moment, even after a green gate. Finish with a summary and point the user at `git status` / `git diff`.
- Factory exception: a run the user starts with `lomo core factory` is that explicit ask. It works in its own worktree on a `factory/*` branch, may commit there (the skills `/implement` and `/code-review` need commits), and never pushes, never touches `master`, never merges. The user reads the branch and merges. `LOMO_FACTORY=1` is set in such a run, and the live-session scripts of `uiverify` refuse to act.
- The work stays uncommitted, so a review's fixed point is `HEAD` (`git diff HEAD`; new files via `git add -N`).
- Keep project decisions and open points in repo files (docs, `.scratch/`), never in an agent-specific memory.
- Work inline; spawn a subagent only when the user asks in that moment or a skill's own instructions dispatch one (e.g. `mattpocock-skills:code-review`). The one standing exception: reading a cited web page with the `web-fetch` agent on a cheaper model than yours (`model: "haiku"`).
- UI mock-ups and alternatives are real QML prototypes in the UI database ([docs/agents/ui-database.md](docs/agents/ui-database.md)), never HTML. Never put a window on the user's screen to verify: `lomo-gallery shot` and `lomo uidb window snap` render headless.


## Agent skills

### Issue tracker

Local markdown files under `.scratch/<feature-slug>/`. See `docs/agents/issue-tracker.md`.

### Triage labels

Five canonical roles (`needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`). See `docs/agents/triage-labels.md`.

### Domain docs

Single-context layout (`GLOSSARY.md` and `docs/adr/` at the repo root). See `docs/agents/domain.md`.
