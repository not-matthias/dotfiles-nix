{
  config,
  lib,
  pkgs,
  ...
}: let
  # Port and folder that `beeper targets add server` picks for its first target.
  port = 23374;
  dataDir = "${config.home.homeDirectory}/.beeper/profiles/server/server";
in {
  options.services.beeper-server.enable = lib.mkEnableOption "Beeper Server, a Beeper client without a screen, and its CLI";

  config = lib.mkIf config.services.beeper-server.enable {
    home.packages = [pkgs.beeper-cli];

    systemd.user.services.beeper-server = {
      Unit.Description = "Beeper Server";
      Service = {
        ExecStart = "${lib.getExe pkgs.beeper-server} --host=127.0.0.1 --port=${toString port} --data-dir=${dataDir} --no-telemetry";
        Restart = "on-failure";
        # The data folder holds messages and keys; the server makes it world-readable.
        UMask = "0077";
      };
      Install.WantedBy = ["default.target"];
    };
  };
}
