# Home Manager half of the `mdpreview` object: the `md-preview` command and the files it reads from `~/.local/share/md-preview`.
#
# `md-preview <file.md>` renders Markdown (GitHub style, Mermaid diagrams) in a LibreWolf window.
{ config, lib, osConfig, repoRoot, ... }:

let
  cfg = config.my.mdpreview;
  link = path: config.lib.file.mkOutOfStoreSymlink "${repoRoot}/objects/mdpreview/${path}";
in
{
  # Set once in the Host Profile (`my.mdpreview.enable`, declared by `system.nix`); this half follows it.
  options.my.mdpreview.enable = lib.mkOption {
    type = lib.types.bool;
    default = osConfig.my.mdpreview.enable;
    description = "`md-preview`, a Markdown (and Mermaid) previewer that opens in LibreWolf.";
  };

  config = lib.mkIf cfg.enable {
    home.file = {
      ".local/bin/md-preview".source = link "sh/md-preview";
      ".local/share/md-preview/md-preview.py".source = link "py/md-preview.py";
      ".local/share/md-preview/marked.min.js".source = link "assets/marked.min.js";
      ".local/share/md-preview/mermaid.min.js".source = link "assets/mermaid.min.js";
    };
  };
}
