{
  config,
  domain,
  flakes,
  lib,
  ...
}: let
  cfg = config.services.language-study;
in {
  imports = [flakes.language-study.nixosModules.default];

  config = lib.mkIf cfg.enable {
    age.secrets.language-study-env.file = ../../../secrets/language-study-env.age;

    # Provision root-owned, mode 0644 Flashgen databases here before activation.
    # Content is read-only; accounts and learner progress live in dataDir.
    systemd.tmpfiles.rules = ["d /var/lib/study-content 0755 root root -"];

    # Caddy sets this header, so login limits count each visitor separately.
    systemd.services.language-study.environment.ADDRESS_HEADER = "X-Forwarded-For";

    services = {
      language-study = {
        contentDbs = {
          de = "/var/lib/study-content/german.db";
          zh = "/var/lib/study-content/sinostack.db";
        };
        environmentFile = config.age.secrets.language-study-env.path;
        host = "127.0.0.1";
        port = 3010;
        origin = "https://study.${domain}";
      };
      caddy.virtualHosts = {
        "study.${domain}".extraConfig = ''
          encode zstd gzip
          reverse_proxy http://127.0.0.1:${toString cfg.port}
        '';
        # Old addresses of the separate German and Chinese services.
        "de.${domain}".extraConfig = "redir ${cfg.origin}{uri}";
        "zh.${domain}".extraConfig = "redir ${cfg.origin}{uri}";
      };
      restic = {
        paths = [cfg.dataDir];
        # Generated speech can be rebuilt from content; only accounts and progress need backup.
        excludes = [cfg.audioCacheDir];
      };
    };
  };
}
