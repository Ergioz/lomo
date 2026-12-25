# NixOS half of the `spotube` object: Spotube pinned to the upstream v6.1.0 build.
#
# Exposes:
#   - `my.spotube.enable`: Upstream Spotube v6.1.0 (uncached .deb wrapper)
{ config, lib, pkgs, ... }:

let
  spotubeCfg = config.my.spotube;

  # Pin Spotube to upstream v6.1.0 (Compose Desktop / GraalVM rewrite) until nixpkgs updates past 5.1.x
  spotube-latest = pkgs.stdenv.mkDerivation rec {
    pname = "spotube";
    version = "6.1.0";

    src = pkgs.fetchurl {
      name = "Spotube-${version}-linux-x86_64.deb";
      url = "https://github.com/team-spotube/spotube/releases/download/v${version}/Spotube-linux-x86_64.deb";
      hash = "sha256-gjMxSVC8v1e6gfvROetPEutul+5mto1NLKjCoFPoeX4=";
    };

    nativeBuildInputs = with pkgs; [
      autoPatchelfHook
      dpkg
      makeWrapper
      wrapGAppsHook3
    ];

    buildInputs = with pkgs; [
      alsa-lib
      cairo
      dbus
      fontconfig
      freetype
      gdk-pixbuf
      glib
      glib-networking
      gtk3
      libGL
      libappindicator
      libnotify
      libpulseaudio
      libsoup_3
      libvlc
      libx11
      libxcursor
      libxext
      libxi
      libxkbcommon
      libxrandr
      libxrender
      libxtst
      pango
      stdenv.cc.cc.lib
      wayland
      webkitgtk_4_1
      zlib
    ];

    dontWrapGApps = true;

    installPhase = ''
      runHook preInstall
      mkdir -p $out/opt/spotube $out/bin
      cp -r usr/* $out/
      cp -r opt/spotube/* $out/opt/spotube/
      substituteInPlace $out/share/applications/spotube.desktop \
        --replace-fail "/opt/spotube/spotube" "spotube"
      runHook postInstall
    '';

    preFixup = ''
      addAutoPatchelfSearchPath "$out/opt/spotube"
      addAutoPatchelfSearchPath "$out/opt/spotube/lib"
    '';

    postFixup = ''
      makeWrapper $out/opt/spotube/spotube $out/bin/spotube \
        "''${gappsWrapperArgs[@]}" \
        --set VLC_PLUGIN_PATH "${pkgs.libvlc}/lib/vlc/plugins" \
        --prefix LD_LIBRARY_PATH : "$out/opt/spotube:$out/opt/spotube/lib:${pkgs.lib.makeLibraryPath buildInputs}" \
        --prefix PATH : "${pkgs.lib.makeBinPath [ pkgs.xdg-user-dirs ]}"
    '';

    meta = pkgs.spotube.meta // {
      homepage = "https://spotube.org/";
      downloadPage = "https://github.com/team-spotube/spotube/releases";
    };
  };
in
{
  options.my.spotube.enable = lib.mkEnableOption "Spotube v6.1.0 desktop client";

  config = lib.mkIf spotubeCfg.enable {
    environment.systemPackages = [ spotube-latest ];
  };
}
