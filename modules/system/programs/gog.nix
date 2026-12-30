{
  pkgs,
  unstable,
  config,
  lib,
  user,
  ...
}: let
  cfg = config.programs.gog;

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
  options.programs.gog.enable = lib.mkEnableOption "gog with sign-in through GNOME Online Accounts";

  config = lib.mkIf cfg.enable {
    services.gnome.gnome-online-accounts.enable = true;

    home-manager.users.${user}.home.packages = [
      (lib.hiPrio gogWithGnomeAccount) # Shadows the plain gog from cli-agents
      pkgs.gnome-online-accounts-gtk # Sign-in window; GNOME Settings is not installed
    ];
  };
}
