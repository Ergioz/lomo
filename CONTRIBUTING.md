# Contributing

Issues and pull requests are welcome. For a larger change, open an issue first.

1. Read [docs/guide.md](docs/guide.md) and, for UI work, [CODING_STANDARDS.md](CODING_STANDARDS.md) and [docs/notch-ui-kit.md](docs/notch-ui-kit.md).
2. Enable the pre-commit checks: `git config core.hooksPath .githooks`.
3. Keep one change per pull request, with files in the object that owns them.
4. Run `lomo core gate` and say what it printed. For UI changes attach a screenshot from the gallery (`lomo-gallery`), never one with personal data.
5. No personal values in modules: they belong in `local.nix`.

Visual styles are chosen by the maintainer (see [docs/agents/ui-database.md](docs/agents/ui-database.md)): propose, do not restyle.

Contributions are accepted under the [MIT license](LICENSE) of the project.
