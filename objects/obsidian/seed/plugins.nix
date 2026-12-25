# Obsidian community plugins pinned for `my.obsidian` (`objects/obsidian/nix/module.nix`).
#
# One entry per plugin: the GitHub repo, the release tag and the hash of each release asset. To
# bump one, change `version`, run `nix hash file --type sha256 --sri <asset>` on the new
# `main.js`, `manifest.json` and `styles.css`, and check `minAppVersion` in its manifest against
# the Obsidian version in `objects/system/nix/desktop.nix`. `id` must equal the `id` in the manifest.
[
  {
    # Formats a note on save: frontmatter, spacing, headings.
    id = "obsidian-linter";
    repo = "platers/obsidian-linter";
    version = "1.35.0"; # needs Obsidian >= 1.14.4
    hashes = {
      "main.js" = "sha256-KxYrizrNftpWTBvMrOtIFkq93+WgAIkjlcgshuHQjTc=";
      "manifest.json" = "sha256-xGLy7A7Qm4WFE/DwsSKgpBto/IIBXlsJGiD1h3lpsVA=";
      "styles.css" = "sha256-rto6ZoBw3h5IZQ0WE6lr0Bjgt7OqX6vchSY1ifEZhjQ=";
    };
  }
  {
    # Comfortable editing of Markdown tables (Tab between cells, auto-align).
    id = "table-editor-obsidian";
    repo = "tgrosinger/advanced-tables-obsidian";
    version = "0.23.2"; # needs Obsidian >= 1.0.0
    hashes = {
      "main.js" = "sha256-z13U3b3evvaMyZzZOog+M4lcfxI9BLxdEQbqbjOLp5E=";
      "manifest.json" = "sha256-aYtPd0ReB9iH8zRQ6vUzoo4Jm3tIP2QvqIM2L/vY/+k=";
      "styles.css" = "sha256-I/ow128Rf9PRYkxMLm3e2r+AmSOZawU0iV+CVOpqOfc=";
    };
  }
  {
    # Tasks inside notes: due dates, recurrence, queries.
    id = "obsidian-tasks-plugin";
    repo = "obsidian-tasks-group/obsidian-tasks";
    version = "8.7.0"; # needs Obsidian >= 1.13.1
    hashes = {
      "main.js" = "sha256-BemHOh6fXhX7csJnrKznioQuhVE6lbD9e2bUaMWOy38=";
      "manifest.json" = "sha256-zWd18l4kk+0p87rofNau9ihfvBkbfkVALYQURsVWXpU=";
      "styles.css" = "sha256-huKXQCc3pk0dLxzQPdKlxBFHImjLRNX8UzL+zRt96vM=";
    };
  }
]
