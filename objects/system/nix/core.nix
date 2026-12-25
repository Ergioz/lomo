# Core system foundation of the `system` object (`my.system.enable`): bootloader, kernel, locale, user.
#
# Provides:
#   - systemd-boot EFI bootloader with "lomo-os · current/previous · kernel · time" entry titles
#   - LTS Linux kernel default (`pkgs.linuxPackages`, overridable per Host Profile)
#   - Nix Flakes & allowUnfree settings
#   - Timezone, language, regional locale and keymap (from `local.nix`)
#   - Primary user account (`username`) with Fish login shell and base groups
#   - dconf backend and baseline system CLI utilities
#   - System-wide fonts: Google Sans Flex (UI text), Google Sans Code (monospace), Material Symbols Rounded (icons)
{ config, lib, pkgs, username, local, ... }:

let
  cfg = config.my.system;

  # The font files kept in home/assets/fonts, installed system-wide: the Google Sans families, and
  # Material Symbols Rounded (icon ligatures for lomo-shell and for Obsidian's interface icons).
  # Electron apps ship an older fontconfig that ignores the user font cache in ~/.local/share/fonts,
  # so Material Symbols has to live here or Obsidian draws the ligature names as text.
  googleSansFonts = pkgs.runCommand "lomo-fonts" { } ''
    install -Dm444 -t $out/share/fonts/truetype \
      ${../../../home/assets/fonts/google-sans}/*.ttf \
      ${../../../home/assets/fonts/google-sans-code}/*.ttf \
      ${../../../home/assets/fonts/material-symbols}/*.ttf
  '';
in
{
  options.my.system.enable =
    lib.mkEnableOption "core NixOS system foundation (bootloader, LTS kernel, locale, primary user)";

  config = lib.mkIf cfg.enable {
    # --- Bootloader & Kernel ---
    boot.loader.systemd-boot.enable = true;
    boot.loader.efi.canTouchEfiVariables = true;
    boot.loader.systemd-boot.configurationLimit = 2;

    system.nixos.label = "kernel-${config.boot.kernelPackages.kernel.version}";

    # Retitle the systemd-boot entries: "lomo-os · current · kernel X · HH:MM dd-MM-yy" for the
    # newest generation and "lomo-os · previous · ..." for the one before (configurationLimit = 2).
    # The kernel comes from the generation's own `kernel` link and the time from the creation
    # time of its profile link (the entry file is rewritten at every switch, so its mtime lies).
    boot.loader.systemd-boot.extraInstallCommands = ''
      export PATH=${pkgs.coreutils}/bin:${pkgs.gnused}/bin:$PATH
      export TZ=${config.time.timeZone}
      entriesDir=/boot/loader/entries
      profiles=/nix/var/nix/profiles
      [ -d "$entriesDir" ] || exit 0
      mapfile -t files < <(ls "$entriesDir"/nixos-generation-*.conf 2>/dev/null | sort -Vr)
      n=0
      for f in "''${files[@]}"; do
        gen=$(basename "$f" .conf); gen="''${gen##*-}"
        link="$profiles/system-$gen-link"
        case $n in
          0) role=current ;;
          1) role=previous ;;
          *) break ;;
        esac
        title="lomo-os · $role"
        kver=$(readlink "$link/kernel" 2>/dev/null | sed -n 's|.*-linux-\([0-9][^/]*\)/.*|\1|p')
        if [ -n "$kver" ]; then title="$title · kernel $kver"; fi
        built=$(stat -c %Y "$link" 2>/dev/null || true)
        if [ -n "$built" ]; then title="$title · $(date -d "@$built" '+%H:%M %d-%m-%y')"; fi
        sed -i "s/^title .*/title $title/" "$f"
        n=$((n + 1))
      done
    '';

    # LTS kernel default for binary-cache stability (overridable per Host Profile).
    boot.kernelPackages = lib.mkDefault pkgs.linuxPackages;

    # --- Nix & Nixpkgs Settings ---
    nix.settings.experimental-features = [ "nix-command" "flakes" ];
    nixpkgs.config.allowUnfree = true;

    # --- Localization, Timezone & Keymap ---
    # The values come from `local.nix`.
    time.timeZone = local.timeZone;

    i18n.defaultLocale = local.locale.default;
    i18n.extraLocaleSettings = lib.genAttrs [
      "LC_ADDRESS"
      "LC_IDENTIFICATION"
      "LC_MEASUREMENT"
      "LC_MONETARY"
      "LC_NAME"
      "LC_NUMERIC"
      "LC_PAPER"
      "LC_TELEPHONE"
      "LC_TIME"
    ] (_: local.locale.regional);

    services.xserver.xkb = {
      layout = local.keyboard.layout;
      variant = "";
    };
    console.keyMap = local.keyboard.layout;

    # --- Shells, dconf & Primary User Account ---
    programs.fish.enable = true;
    programs.dconf.enable = true;

    users.users.${username} = {
      isNormalUser = true;
      description = local.fullName;
      shell = pkgs.fish;
      extraGroups = [
        "networkmanager"
        "wheel"
        "input"
        "video"
      ];
      packages = [ ];
    };

    # --- Essential System Administration Packages ---
    environment.systemPackages = with pkgs; [
      fish
      efibootmgr
      parted
    ];

    # --- System-Wide Fonts ---
    fonts.packages = [
      googleSansFonts
      pkgs.nerd-fonts.jetbrains-mono
    ];

    # Normal text is Google Sans Flex, monospace is Google Sans Code. Every app
    # that asks fontconfig for `sans-serif` or `monospace` follows these.
    fonts.fontconfig.defaultFonts = {
      sansSerif = [ "Google Sans Flex" "Google Sans" ];
      monospace = [ "Google Sans Code" "JetBrainsMono Nerd Font" ];
    };
  };
}
