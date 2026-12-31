{
  domain,
  unstable,
  config,
  lib,
  ...
}: {
  options.services.caddy.virtualHosts = lib.mkOption {
    type = lib.types.attrsOf (lib.types.submodule {
      config.extraConfig = lib.mkBefore ''
        @notLocalOrTailnet {
          not remote_ip 127.0.0.1 ::1
          not remote_ip 100.64.0.0/10 fd7a:115c:a1e0::/48
        }
        respond @notLocalOrTailnet "Local or tailnet access only" 403
      '';
    });
  };

  config = {
    # TODO: Turn into options, with tailnetName

    # TODO: https://github.com/frahz/nix-config/blob/9fefb303a64ce1f4169169597c5a1acac3b00d7e/hosts/chibi/services/caddy.nix#L30
    networking.hosts = {
      # I'm only ever going to use this on my laptop.
      "127.0.0.1" = [
        "laptop.local"
      ];
      "100.126.233.5" = [
        "desktop.local"
      ];
    };

    # Prevent nginx from being enabled alongside Caddy
    services.nginx.enable = false;

    services.caddy = {
      # Caddy takes these only for all sites at once, and only one `servers` block.
      globalConfig = ''
        servers {
          # Text shared to taskwarrior-web arrives in a GET URL. The default is about 16 KB of
          # headers. The app allows 1 MiB as well.
          max_header_size 1MiB
          # The phone keeps a connection to matej open for notifications, and every probe wakes it.
          # The default is 15 seconds. matej sends a line every 10 minutes, so the probes only start
          # when that stops.
          keepalive_idle 11m
        }
      '';
      environmentFile = config.age.secrets.duckdns.path;
      package = unstable.caddy.withPlugins {
        plugins = ["github.com/caddy-dns/duckdns@v0.5.0"];
        hash = "sha256-nRCfz4tNTP6wQZShcFzZX7y3r8T71gq8WEQZ4MViY7U=";
      };

      virtualHosts."*.${domain}".extraConfig = ''
        tls {
            dns duckdns {env.DUCKDNS_TOKEN}
        }
      '';

      virtualHosts."${domain}".extraConfig = ''
        respond "Hello, world!"
      '';
      virtualHosts."${domain}/test".extraConfig = ''
        respond "Path works!"
      '';
      virtualHosts."test.${domain}".extraConfig = ''
        respond "Subdomains work!"
      '';

      # Docker services (not yet here)
      #
      virtualHosts."immich.${domain}".extraConfig = ''
        encode zstd gzip

        reverse_proxy http://127.0.0.1:2283
      '';
    };
  };
}
