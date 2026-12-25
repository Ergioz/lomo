# Guide: settings, daily use, extending

How to live with the configuration after installing it. The structure behind it is in [agents/objects.md](agents/objects.md).

## Layout

```text
flake.nix      inputs, host builder, checks
local.nix      everything that differs between people
core/          the `lomo` dispatcher, the gate, manifest tooling
objects/       one folder per capability (nix/, qml/, sh/, rs/, data/)
home/assets/   fonts, wallpapers, icons, seeds
docs/          this guide, ADRs, reference documents
```

`lomo` lists the objects and their verbs. `lomo-map [area|keyword]` says which file owns what.

## Settings

`local.nix` holds the username, git identity, time zone, language, keyboard and the objects a generated host enables (`dev.docker` means `my.dev.docker.enable`). A Host Profile is `objects/system/nix/hosts/<host>/`: a `default.nix` next to the machine's `hardware-configuration.nix`. The flake exposes one `nixosConfigurations.<host>` per folder; Host Profiles can also live in a private flake (below).

## Keeping your settings in your own flake

The repository exposes `lib.mkHost { hostName, hostDir, local }`, so `local.nix` and the Host Profiles can live in a separate private flake that has this one as its `lomo` input:

```nix
outputs = { lomo, ... }: {
  nixosConfigurations.laptop = lomo.lib.mkHost {
    hostName = "laptop";
    hostDir = ./hosts/laptop;
    local = import ./local.nix;
  };
};
```

Put it in `~/lomo-private` (or point `LOMO_PRIVATE` at it) and `lomo session switch` builds from it, using your `~/lomo` checkout.

## The installer

`./install.sh --help` lists the options. It clones the repository if needed, asks for name, host name, time zone, language, keyboard, git identity and objects, writes `local.nix` and the Host Profile, stages them and switches only after a confirmation.

## Daily use

```sh
lomo session status    # is the shell or the daemon stale?
lomo session switch    # sudo nixos-rebuild switch for this host
lomo core gate         # before committing
nix flake update       # new package versions; commit flake.lock
```

Flakes only see tracked files: after creating one, run `git add -N <file>`.

Edits to QML under `objects/`, to palettes and to the Niri config apply at once, because they are linked into `~/.config`. Set `my.session.liveReload = false` on a host to use immutable store links.

## Themes

```sh
lomo-ctl theme import <wallpaper> <name>   # palette JSON in objects/theme/data/palettes/
lomo-ctl theme apply <name> <dark|light>   # render every theme target
```

## Extending

- **A package or app:** add it to the `nix/module.nix` of the object it belongs to; a general command-line tool goes in `objects/shell/nix/module.nix`.
- **A new capability:** a folder `objects/<name>/` with an `object.toml` and `nix/system.nix` declaring `my.<name>.enable`, then enable it in the Host Profile. The flake finds it.
- **A script:** `objects/<name>/sh/`, deployed by that object's module and, if wanted, listed as a `[verbs.*]` entry.
- **A per-machine setting:** in that host's `default.nix`. Do not branch on the host name elsewhere.
