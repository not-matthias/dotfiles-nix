{
  config,
  domain,
  flakes,
  lib,
  pkgs,
  user,
  ...
}: let
  home = config.users.users.${user}.home;
  package = flakes.matej.packages.${config.nixpkgs.hostPlatform.system}.default;
  port = 8792;
  owner = "not-matthias@github";
  # android/build.sh --publish puts new versions of the app into its folder android.
  published = "/var/lib/matej";
  authSocket = config.services.tailscaleAuth.socketPath;
in {
  options.services.matej.enable = lib.mkEnableOption "matej, one omp agent to talk to from the phone";

  config = lib.mkIf config.services.matej.enable {
    # A user service: omp needs the user's logins, projects and Tern's session daemon.
    home-manager.users.${user}.systemd.user.services.matej = {
      Unit.Description = "matej: omp for the matej app";
      Service = {
        # A login shell, for the PATH and environment omp and its tools expect.
        ExecStart = "${lib.getExe pkgs.bash} -lc 'exec ${lib.getExe package}'";
        Environment = [
          "MATEJ_PORT=${toString port}"
          "MATEJ_OWNER=${owner}"
        ];
        Restart = "always";
        RestartSec = 2;
      };
      Install.WantedBy = ["default.target"];
    };
    # Starts the user services at boot, before any login.
    users.users.${user}.linger = true;

    systemd.tmpfiles.rules = ["d ${published}/android 0755 ${user} users -"];

    # Tells Caddy which Tailscale user a request comes from.
    services.tailscaleAuth.enable = true;
    systemd.services.caddy.serviceConfig.SupplementaryGroups = [config.services.tailscaleAuth.group];

    services = {
      # The phone keeps a connection open for notifications, and every probe wakes it. The default is 15
      # seconds. The server sends a line every 10 minutes, so the probes only start when that stops.
      caddy.globalConfig = ''
        servers {
          keepalive_idle 11m
        }
      '';
      # matej runs commands as the user, so being on the tailnet is not enough.
      caddy.virtualHosts."matej.${domain}".extraConfig = ''
        forward_auth unix/${authSocket} {
          uri /
          header_up Remote-Addr {remote_host}
          header_up Remote-Port {remote_port}
          copy_headers Tailscale-User>Tailscale-User-Login
        }
        @app {
          path /android/*
          header Tailscale-User-Login ${owner}
        }
        handle @app {
          root * ${published}
          file_server
        }
        reverse_proxy http://127.0.0.1:${toString port}
      '';
      # The agent's memory, received pictures and the Android signing key.
      restic.paths = ["${home}/.local/share/matej"];
    };
  };
}
