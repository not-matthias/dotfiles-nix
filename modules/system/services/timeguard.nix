{
  config,
  lib,
  flakes,
  ...
}: let
  cfg = config.services.timeguard;
in {
  imports = [flakes.timeguard.nixosModules.default];

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [cfg.package];

    age.secrets.timeguard-rules = {
      file = ../../../secrets/timeguard-rules.age;
      owner = "root";
      group = "timeguard-proxy";
      mode = "0440";
    };

    services.timeguard.rulesFile = config.age.secrets.timeguard-rules.path;

    systemd = {
      services.timeguard.unitConfig.RefuseManualStop = true;
      targets.timeguard-guard = {
        description = "Keep Timeguard running";
        wantedBy = ["multi-user.target"];
        unitConfig = {
          Upholds = "timeguard.service";
          RefuseManualStop = true;
        };
      };
    };
  };
}
