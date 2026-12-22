{
  config,
  flakes,
  pkgs,
  lib,
  domain,
  ...
}: let
  cfg = config.services.gitea;
in {
  config = lib.mkIf cfg.enable {
    services.gitea = {
      package = flakes.nixpkgs-service-updates.legacyPackages.${pkgs.stdenv.hostPlatform.system}.gitea;
      settings = {
        server = {
          HTTP_HOST = "0.0.0.0";
          HTTP_PORT = 11430;

          ROOT_URL = "https://git.${domain}";
        };
        service = {
          DISABLE_REGISTRATION = true;
          REQUIRE_SIGNIN_VIEW = true;
        };
      };
      dump = {
        enable = true;
        interval = "weekly";
        backupDir = "/var/backup/gitea";
        type = "tar.zst";
      };
    };

    services.caddy.virtualHosts."git.${domain}".extraConfig = ''
      encode zstd gzip
      reverse_proxy http://127.0.0.1:11430
    '';

    services.restic.paths = ["/var/lib/gitea"];
  };
}
