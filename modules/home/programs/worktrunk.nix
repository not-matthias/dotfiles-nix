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
    home.packages = [pkgs.worktrunk pkgs.fuse-overlayfs];

    # Share gitignored build caches (target/, node_modules/) with new worktrees:
    # reflinked where the filesystem can, else mounted with fuse-overlayfs.
    xdg.configFile."worktrunk/config.toml" = {
      force = true;
      source = (pkgs.formats.toml {}).generate "worktrunk-config.toml" {
        post-start.copy = "wt step copy-ignored";
        step.copy-ignored.overlay = true;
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
