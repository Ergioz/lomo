# NixOS half of the `tubehaus` object: the local self-hosted TubeHaus Docker stack on 127.0.0.1:8480.
#
# Exposes:
#   - `my.tubehaus.enable`: Local self-hosted TubeHaus Docker stack on 127.0.0.1:8480 (turns on `my.dev.docker`)
{ config, lib, ... }:

let
  cfg = config.my.tubehaus;
in
{
  options.my.tubehaus.enable = lib.mkEnableOption "TubeHaus local self-hosted Docker stack";

  config = lib.mkIf cfg.enable {
    my.dev.docker.enable = lib.mkDefault true;

    networking.hosts."127.0.0.1" = [ "tubehaus.localhost" ];

    systemd.tmpfiles.rules = [
      "d /var/lib/tubehaus/data 0755 root root -"
    ];

    virtualisation.oci-containers = {
      backend = "docker";
      containers = {
        tubehaus = {
          image = "ghcr.io/biolend83/tubehaus:latest";
          ports = [ "127.0.0.1:8480:8080" ];
          environment = {
            HT_WARP = "0";
          };
          volumes = [
            "/var/lib/tubehaus/data:/data"
          ];
          extraOptions = [ "--init" ];
        };

        tubehaus-web = {
          image = "ghcr.io/biolend83/tubehaus-web:latest";
          dependsOn = [ "tubehaus" ];
          environment = {
            TUBEHAUS_SITE = ":8080";
            TUBEHAUS_AUTH = "none";
            TUBEHAUS_SERVER = "127.0.0.1:3010";
          };
          extraOptions = [ "--network=container:tubehaus" ];
        };

        tubehaus-bgutil = {
          image = "brainicism/bgutil-ytdlp-pot-provider:latest";
          dependsOn = [ "tubehaus" ];
          extraOptions = [ "--network=container:tubehaus" ];
        };
      };
    };
  };
}
