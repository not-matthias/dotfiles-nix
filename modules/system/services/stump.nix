{
  lib,
  config,
  domain,
  ...
}: let
  cfg = config.services.stump;
in {
  # Keep the OCI-container setup; nixpkgs 26.11 ships its own services.stump.
  disabledModules = ["services/web-apps/stump.nix"];

  options.services.stump = {
    enable = lib.mkEnableOption "Enable stump";
    booksDir = lib.mkOption {
      type = lib.types.str;
      default = "/mnt/data/personal/books";
      description = "Path to the books library directory";
    };
  };

  config = lib.mkIf cfg.enable {
    virtualisation.oci-containers.containers.stump = {
      image = "docker.io/aaronleopold/stump:0.1.16";
      environment = {
        PUID = "1000";
        PGID = "1000";

        # https://www.stumpapp.dev/guides/configuration/server-options
        STUMP_ENABLE_UPLOAD = "true";
        STUMP_PORT = "10801";
        STUMP_MAX_FILE_UPLOAD_SIZE = "83886080"; # 80MB
        STUMP_TRUST_PROXY_HEADERS = "true";
      };
      ports = [
        "10801:10801/tcp"
      ];
      volumes = [
        "/var/lib/stump/config:/config"
        "${cfg.booksDir}:/data"
      ];
    };

    services.caddy.virtualHosts."books.${domain}".extraConfig = ''
      encode zstd gzip
      reverse_proxy http://127.0.0.1:10801
    '';
  };
}
