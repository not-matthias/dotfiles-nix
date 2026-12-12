{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.programs.worktrunk;
in {
  # Keep the local module; home-manager 26.11 ships its own programs.worktrunk.
  disabledModules = ["programs/worktrunk.nix"];

  options.programs.worktrunk.enable = lib.mkEnableOption "Worktrunk git worktree manager";

  config = lib.mkIf cfg.enable {
    home.packages = [pkgs.worktrunk];

    # Reflink gitignored build caches (target/, node_modules/) into new worktrees.
    # Only on reflink-capable filesystems: elsewhere it would be a full copy.
    xdg.configFile."worktrunk/config.toml" = {
      force = true;
      source = (pkgs.formats.toml {}).generate "worktrunk-config.toml" {
        post-start.copy = ''case "$(stat -f -c %T .)" in btrfs|xfs) wt step copy-ignored ;; esac'';
      };
    };

    programs.fish = {
      # Shell integration lets `wt switch` change the current directory.
      interactiveShellInit = ''
        ${lib.getExe pkgs.worktrunk} config shell init fish | source
      '';
      shellAbbrs = {
        "wts" = "wt switch";
        "wtsc" = "wt switch --create";
      };
    };
  };
}
