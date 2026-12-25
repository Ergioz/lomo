# NixOS half of the `niri` object: the compositor, explicit XDG portal routing, audio/Bluetooth backends and the core GUI apps.
#
# Exposes:
#   - `my.niri.enable`: Niri Wayland compositor, explicit XDG portal routing
#     (`FileChooser=gtk`, `ScreenCast=gnome`), PipeWire, Bluetooth, and core GUI apps
{ config, lib, pkgs, ... }:

let
  cfg = config.my.niri;
in
{
  options.my.niri.enable = lib.mkEnableOption "Niri Wayland compositor, XDG portals, audio/bluetooth, and core desktop apps";

  config = lib.mkIf cfg.enable {
    programs.niri.enable = true;

    # Audio & Bluetooth backends consumed by lomo-shell (Pipewire & Bluetooth QML modules)
    services.pipewire = {
      enable = lib.mkDefault true;
      alsa.enable = lib.mkDefault true;
      pulse.enable = lib.mkDefault true;
    };
    hardware.bluetooth.enable = lib.mkDefault true;
    hardware.bluetooth.powerOnBoot = lib.mkDefault false;

    # GNOME Keyring for org.freedesktop.impl.portal.Secret
    services.gnome.gnome-keyring.enable = lib.mkDefault true;

    # Explicit XDG Desktop Portal routing for Niri (ADR-0004):
    # FileChooser=gtk avoids xdg-desktop-portal-gnome's Nautilus dependency while
    # preserving ScreenCast=gnome for Niri screen sharing.
    xdg.portal = {
      enable = true;
      extraPortals = with pkgs; [
        xdg-desktop-portal-gtk
        xdg-desktop-portal-gnome
      ];
      config.niri = {
        default = [ "gnome" "gtk" ];
        "org.freedesktop.impl.portal.Access" = [ "gtk" ];
        "org.freedesktop.impl.portal.Notification" = [ "gtk" ];
        "org.freedesktop.impl.portal.Secret" = [ "gnome-keyring" ];
        "org.freedesktop.impl.portal.ScreenCast" = [ "gnome" ];
        "org.freedesktop.impl.portal.FileChooser" = [ "gtk" ];
      };
    };

    # Obsidian itself is installed by `objects/obsidian/nix/system.nix`.
    environment.systemPackages = (with pkgs; [
      ghostty
      loupe
      papers
      zed-editor
      bibata-cursors
      adw-gtk3
      (vimix-icon-theme.override { colorVariants = [ "standard" ]; })
      qt6Packages.qt6ct
      grim
      slurp
      wtype
      wl-clipboard
      libnotify
      gtk3
      glib
    ]);
  };
}
