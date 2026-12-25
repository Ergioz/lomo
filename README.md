# lomo

A declarative NixOS desktop built on the [Niri](https://github.com/niri-wm/niri) scrolling compositor, with its own shell written in [Quickshell](https://quickshell.org) and a small Rust companion, `lomo-ctl`. One flake describes the system, the dotfiles, the theme and the tools, so two machines can be identical.

![The notch open on the system monitor](docs/screenshots/hero.png)

| Clock and calendar | Themes | Weather, light mode |
| --- | --- | --- |
| ![Clock panel with calendar](docs/screenshots/clock.png) | ![Theme panel](docs/screenshots/theme.png) | ![Hourly weather](docs/screenshots/weather.png) |

The screenshots use sample data and are regenerated with `objects/uiverify/sh/lomo-showcase`.

> [!NOTE]
> This started as one person's configuration. It is shared as it is: expect opinions, and read before you switch.

## What you get

- **One notch for everything.** A dynamic island at the top of the screen holds the clock, calendar, weather, media, Wi-Fi, Bluetooth, VPN, audio, system monitor, power and theme panels. Every panel works from the keyboard.
- **A theme that follows through.** A palette is imported from a wallpaper, can be edited by hand, and is applied to the shell, Niri, GTK, Qt, the terminal, the editor, the browser and Obsidian.
- **Opt-in objects.** Each capability lives in `objects/<name>/` with its Nix modules, QML, scripts and data, behind a single `my.<name>.enable` switch.
- **Verification built in.** A UI kit gallery on a mock daemon, screenshot and key-press tools, lints and a scoped gate (`lomo core gate`).
- **Ready for coding agents.** [`AGENTS.md`](AGENTS.md) is the map, `docs/agents/` holds the details.

## Requirements

- An installed NixOS on `x86_64-linux`. The installer does not partition or format anything.
- A Wayland-capable GPU.
- Developed on an Intel laptop. Other hardware is not tested.

## Install

```sh
git clone https://github.com/Ergioz/lomo.git ~/lomo
~/lomo/install.sh --no-switch   # asks a few questions, writes local.nix and a Host Profile
```

Read what it wrote, then run the `nixos-rebuild switch` command it prints. Without `--no-switch` the installer offers to switch itself. The checkout must stay in `~/lomo`, because the shell and the Niri config are linked to it and reload on edit.

## First keys

| Key | Action |
| --- | --- |
| `Mod+Space` | Application launcher |
| `Mod+Comma` | Control Center |
| `Mod+M` | System monitor |
| `Mod+Y` | Themes and wallpapers |
| `Mod+T` / `Mod+Q` / `Mod+E` | Terminal, browser, files |
| `Mod+Alt+L` | Lock |
| `Mod+Shift+/` | All key bindings |

## Documentation

| Read | For |
| --- | --- |
| [docs/guide.md](docs/guide.md) | settings, daily use, adding packages, objects and hosts |
| [docs/agents/objects.md](docs/agents/objects.md) | how an object is laid out, the `lomo` dispatcher |
| [docs/agents/theme-pipeline.md](docs/agents/theme-pipeline.md) | how a theme reaches each application |
| [docs/notch-ui-kit.md](docs/notch-ui-kit.md) | the widgets and conventions of the shell |
| [docs/adr/](docs/adr/) | why it is built this way |
| [GLOSSARY.md](GLOSSARY.md) | the words the project uses |

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). Security reports: [SECURITY.md](SECURITY.md).

## Credits

Built on [NixOS](https://nixos.org), [Home Manager](https://github.com/nix-community/home-manager), [Niri](https://github.com/niri-wm/niri), [Quickshell](https://quickshell.org) and [matugen](https://github.com/InioX/matugen). Fonts: Google Sans Flex, Google Sans Code and Material Symbols.

## License

The code and configuration are MIT licensed ([`LICENSE`](LICENSE)). Bundled third-party files keep their own licences: the fonts ([`home/assets/fonts/NOTICE.md`](home/assets/fonts/NOTICE.md)) and the `marked` and `mermaid` libraries (MIT, next to the files in `objects/mdpreview/assets/`).
