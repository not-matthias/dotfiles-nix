{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.programs.cli-agents.oh-my-pi;

  sync = pkgs.writeShellApplication {
    name = "managed-skills-sync";
    runtimeInputs = with pkgs; [coreutils gh git gnugrep libnotify];
    text = builtins.readFile ./managed-skills-sync.sh;
  };
in {
  options.programs.cli-agents.oh-my-pi.managedSkillsSync.enable =
    lib.mkEnableOption "hourly two-way sync of ~/.omp/agent/managed-skills with its git remote";

  config = lib.mkIf (cfg.enable && cfg.managedSkillsSync.enable) {
    home.packages = [sync];

    systemd.user.services.managed-skills-sync = {
      Unit.Description = "Sync omp managed skills with their git remote";
      Service = {
        Type = "oneshot";
        ExecStart = lib.getExe sync;
      };
    };

    systemd.user.timers.managed-skills-sync = {
      Unit.Description = "Sync omp managed skills hourly";
      Timer = {
        OnCalendar = "hourly";
        RandomizedDelaySec = "5m";
        Persistent = true;
      };
      Install.WantedBy = ["timers.target"];
    };
  };
}
