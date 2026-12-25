{
  config,
  lib,
  pkgs,
  unstable,
  ...
}: let
  anyCliAgentEnabled =
    builtins.any (agent: agent.enable or false) (builtins.attrValues (builtins.removeAttrs config.programs.cli-agents ["programSkills"]));

  # Logs gog in with the first Google account from GNOME Online Accounts, which
  # hands out short-lived tokens over D-Bus. Without such an account, gog uses
  # its own stored credentials.
  gogWithGnomeAccount = pkgs.writeShellApplication {
    name = "gog";
    runtimeInputs = with pkgs; [jq systemd];
    text = ''
      goa() {
        busctl --user --json=short call org.gnome.OnlineAccounts "$@"
      }

      if [[ -z "''${GOG_ACCESS_TOKEN:-}" ]]; then
        account=$(goa /org/gnome/OnlineAccounts org.freedesktop.DBus.ObjectManager GetManagedObjects 2>/dev/null \
          | jq -r 'first(.data[0] | to_entries[] | select(.value["org.gnome.OnlineAccounts.Account"].ProviderType.data == "google") | .key)') || account=""
        if [[ -n "$account" ]]; then
          if response=$(goa "$account" org.gnome.OnlineAccounts.OAuth2Based GetAccessToken); then
            GOG_ACCESS_TOKEN=$(jq -r '.data[0]' <<<"$response")
            export GOG_ACCESS_TOKEN
          else
            echo "gog: no token from GNOME Online Accounts; sign in again with gnome-online-accounts-gtk" >&2
          fi
        fi
      fi

      exec ${lib.getExe' unstable.gogcli "gog"} "$@"
    '';
  };
in {
  options.programs.cli-agents.programSkills = lib.mkOption {
    type = lib.types.attrsOf lib.types.path;
    default = {};
    description = "Program-owned skill directories keyed by exposed skill name; values are directories containing SKILL.md.";
  };
  imports = [
    ./claude/default.nix
    ./codex/default.nix
    ./hermes/default.nix
    ./amp/default.nix
    ./oh-my-pi/default.nix
  ];

  config = lib.mkIf anyCliAgentEnabled {
    home.packages = with pkgs; [
      ast-grep
      rizin
      # ghidra-cli
      unstable.gogcli
      (lib.hiPrio gogWithGnomeAccount)
      jq
      mcporter
    ];

    # Exclude shared agent scratch/working files from git by default
    programs.git.ignores = lib.mkAfter [".agents"];
  };
}
