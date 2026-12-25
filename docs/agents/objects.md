# Objects: the `object.toml` format and the `lomo` dispatcher

An **object** is a unit of study and implementation (LibreWolf, the notch, the home layout, ...). It lives in `objects/<name>/` with a manifest `object.toml` and one folder per file type (a **part**: `nix/`, `qml/`, `js/`, `css/`, `py/`, `rs/`, `sh/`, `data/`, `seed/`, `assets/`). A folder with its own manifest inside an object is a child object. Plan and decisions: `.scratch/modular-objects/plan.md`; ADR: `docs/adr/0005-objects-and-the-lomo-dispatcher.md`.

Every tracked file has an owner: an object folder or an `owns` glob. The lint is strict (the temporary `legacy` owner of the migration was removed on 2026-12-21): a new file must go in an object folder or be claimed by one. Two explicit claims on one file are an error. An object can be **manifest-first**: declare the files where they are (`owns`), get its verbs, hazards and `check` at once, and move the files later (none does any more: the last one, `userenv`, was split into `shell`, `terminal`, `session` and `niri` on 2026-12-21; the binary assets stay in `home/assets/` because the palettes name the wallpapers by absolute path, and `shell` claims them with `owns`). `lomo-ctl` (crate in `rs/`, package in `nix/`), `theme` (`data/`), `niri` (`data/`, `nix/`) and `system` (Feature Modules and Host Profiles in `nix/`) were moved into their folders on 2026-12-21; the HUD runtime (`my.ui.enable`) is in `session/nix/` and the greeter (`my.ui.greeter.*`) in `lockscreen/nix/`. A file that moves needs its Live Link or Nix import updated and a `switch`.

## Manifest

```toml
# Header sentence (what the object is for): it is the map entry.
name = "home-layout"            # equals the folder name, unique in the repo
layer = "system"                # one of core/layers.toml (frozen list)
summary = "One line for `lomo` and the map."
depends = ["other-object"]      # optional; same or lower layer, no cycles (see "Layer rule")
owns = ["some/file/*"]          # optional: files OUTSIDE this folder that belong here (migration only)
touches = ["flake.nix"]         # optional: shared files this object edits but does not own

[nix]                           # optional; the flake discovers it, nothing else to register
home = "nix/module.nix"         # Home Manager module (imported for the user)
system = "nix/system.nix"       # NixOS module (declares `my.<name>.enable`; an object with only a `home` half still needs it)
option = "my.home-layout.enable" # the single enable option of the object, `my.<name>.enable` (an object without one applies to every host)

[gate]                          # optional: what a changed file needs from `lomo core gate` (see below)
rust = ["objects/x/rs/src/*"]   # flags: rust (clippy + tests), qml (qml-lint, gallery smoke), nix (flake check), fox (LibreWolf smoke), ignore

[parts.sh]                      # tooling per part: run by `check`; {files} = the part's files, {dir} = its folder
lint = "shellcheck -S warning {files}"
test = "..."                    # optional

[verbs.audit]                   # a verb of this object
run = "sh/audit"                # executable, relative to the object folder
summary = "One line."
args = ["path?"]                # names; `name?` is optional, `name...` takes any number (count is enforced)
cache = false                   # `check` only: skip the "unchanged" answer (default true)

[hazards.screen]                # optional: setup and restore around the listed verbs
summary = "Borrows a screen."
verbs = ["see", "loop"]
setup = "sh/borrow-screen"
restore = "sh/return-screen"
```

Every file under the object folder is owned by the object (the deepest folder with a manifest wins). `owns` globs add files elsewhere; `*` matches across directories. A tracked file with zero owners or with two fails `lomo core lint`.

### The `[gate]` table

`lomo core gate` decides its steps from the files changed against `HEAD`, and the rules live in the manifests, not in the script. Each key is a flag and each value a list of repository-relative globs (`*` crosses `/`): `rust` (cargo clippy and tests), `qml` (qml-lint, gallery smoke), `nix` (flake check), `fox` (LibreWolf smoke), `ignore` (nothing to run). A changed file that matches a flag glob asks for that step (all matching flags apply); a file that matches only `ignore` asks for nothing; a file that matches nothing is treated as something that builds (`nix`). The generic QML and notes rules are in the `core` manifest, the Rust and LibreWolf ones in `lomo-ctl` and `librewolf`. `lomo core gate --scope` prints the result for the current changes; `LOMO_GATE_FILES="a b"` tries a file list.

## Commands

```
lomo                            objects by layer
lomo <object> info              layer, files, verbs, hazards, dependents
lomo <object> check [--force]   part lint/test, host eval for touched Nix, dependents; cached on a hash of its files
lomo <object> <verb> [args]     a declared verb
lomo core lint | map | stats    manifests and ownership | layer tree | call log summary
```

- A verb that runs long steps sources `core/sh/lib/verb.sh` and gets the same look as `check` for free: `verb_begin`, `verb_stage <i> <n> <label> cmd...` (live stage line, full log in `~/.local/state/lomo/logs/<object>.<verb>.log`, typical times remembered), then `verb_ok "details"` or `verb_fail "what" "details"`. Result line: `<object> <verb>: ok (details, log: ...)` or `FAILED at <stage> (full log: ...)`. See `objects/session/sh/` for examples.
- Output contract: exit code, one summary line on stdout, details only on failure. `check --json` prints one JSON object.
- `check` evaluates (no build) the hosts whose profile enables the object when its Nix files changed; a green result is cached in `~/.local/state/lomo/cache/`.
- Progress: `check` plans its stages first. On a terminal it draws a live line `[####----] 50% (3/4) eval laptop 12s/~30s  <last output line>` on stderr (the percentage mixes finished stages with the time of the last green run; the last line shows the stage is alive). `--progress=plain` prints one line per stage, `none` nothing; without a terminal (agents, pipes) the default is none. Each stage's full output goes to `~/.local/state/lomo/logs/<object>.check.log`; a failure prints the last 40 lines of the failing stage on stdout. Stage times of the last green run are kept in `~/.local/state/lomo/cache/<object>.times`. Verbs that run other commands draw through `stage_run` (`core/sh/lib/progress.sh`).
- Every call is appended to `~/.local/state/lomo/calls.log`; `lomo core stats` summarises it.
- The dispatcher is a Live Link (`~/.local/bin/lomo` -> `core/sh/lomo`), so editing it needs no switch. It reads TOML with `yq` (`yq-go`); without it installed it borrows it from nixpkgs.
- Reserved but not implemented yet: `format` in a part.

## Layer rule (`lomo core lint`, stage `layers`; tests: `core/sh/test-layers`)

- An edge A → B is a name in A's `depends` or a QML directory import (`import "../../b/qml"`) in a file of A that lands in B's folder. It must not point to a higher layer; the same layer is fine; cycles fail.
- `core` is infrastructure: edges to and from it are ignored. A child object declares a layer not higher than its parent's.
- A QML import into another object that is not in `depends` fails, and so does an import whose folder does not exist or leaves the repo.
- An import into a folder no object owns is an error. A `depends` between two objects with QML and no import between them is a warning (it can be real through Nix or the daemon).
- If the shell needs to command a higher object (the notch driving the window box), go through the daemon, not an import.
