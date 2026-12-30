# TODO: Configure screen sharing
#  wl-present mirror eDP-1
{
  user,
  lib,
  flakes,
  config,
  pkgs,
  ...
}: let
  pointer = config.stylix.cursor;
  cfg = config.desktop.niri;
  hm = config.home-manager.users.${user};
in {
  config = lib.mkIf cfg.enable {
    age.secrets.flashgen-token = {
      file = ../../../../../secrets/flashgen-token.age;
      owner = user;
    };

    home-manager.users.${user} = {
      imports = [
        flakes.niri.homeModules.niri
        ./keybinds.nix
        ./autostart.nix
        ./env.nix
        ./input.nix
      ];

      programs = {
        swaylock.enable = true;
        quickshellBar = {
          enable = true;
          flashgenWordOfHour.tokenFile = config.age.secrets.flashgen-token.path;
        };
        vicinae.enable = true;
      };
      services = {
        swayidle.enable = true;
        awww = {
          enable = true;
          wallpaper = ../../hyprland/home/wallpaper.png;
        };
        hokum.enable = true;
      };

      xdg.portal = {
        enable = true;
        extraPortals = with pkgs; [
          xdg-desktop-portal-gtk
          xdg-desktop-portal-gnome
        ];
        xdgOpenUsePortal = true;
      };

      programs.niri = {
        enable = true;
        package = pkgs.niri;
        settings = {
          xwayland-satellite.enable = true;
          prefer-no-csd = true;
          hotkey-overlay.skip-at-startup = true;

          cursor = {
            size = pointer.size;
            theme = "${pointer.name}";
          };

          # Monitor outputs
          # NOTE: Change refresh rate at runtime: niri msg output <name> mode <width>x<height>@<refresh>
          # NOTE: First output in the list is the primary/default monitor
          outputs = {
            "DP-3" = {
              variable-refresh-rate = false;
              # Positioned to the left of the laptop monitor (eDP-1 at 0,0).
              # DP-3 logical size is 2560x1440 (scale 1), so x = -2560.
              position = {
                x = -2560;
                y = 0;
              };
            };
            "DP-1".variable-refresh-rate = true;
            "DP-2".variable-refresh-rate = true;
            "eDP-1" = {
              variable-refresh-rate = true;
              scale = 1.5;
            };
          };

          # Window appearance
          layout = {
            background-color = "transparent";
            gaps = 8;
            struts = {
              left = 4;
              right = 4;
              top = 4;
              bottom = 4;
            };
            preset-column-widths = [
              {proportion = 1. / 3.;}
              {proportion = 1. / 2.;}
              {proportion = 2. / 3.;}
            ];
            default-column-width.proportion = 1. / 2.;

            focus-ring = {
              enable = true;
              width = 3;
              active.color = "#ef5350";
              inactive.color = "#595959";
            };

            border = {
              enable = false;
              width = 2;
              active.color = "#ef5350";
              inactive.color = "#595959";
            };

            tab-indicator.position = "top";
            tab-indicator.place-within-column = true;
          };
          animations = {
            enable = true;
            slowdown = 0.5;
          };

          # Named workspaces to prevent auto-deletion when empty
          workspaces = let
            main-monitor = cfg.mainMonitor;
          in {
            "1" = {
              name = "web";
              open-on-output = main-monitor;
            };
            "2" = {
              name = "code";
              open-on-output = main-monitor;
            };
            "3" = {
              name = "notes";
              open-on-output = main-monitor;
            };
            "4" = {
              name = "chat";
              open-on-output = main-monitor;
            };
            "5" = {
              name = "music";
              open-on-output = main-monitor;
            };
            "99" = {
              name = "scratchpad";
              open-on-output = main-monitor;
            };
          };

          # Enable shadows and rounded corners for windows
          window-rules = [
            # Default rule for all windows
            {
              matches = [{}];
              shadow.enable = false;
              geometry-corner-radius = {
                bottom-left = 5.0;
                bottom-right = 5.0;
                top-left = 5.0;
                top-right = 5.0;
              };
              clip-to-geometry = true;
            }
            # Browsers on workspace "web"
            {
              open-on-workspace = "web";
              open-maximized = true;
              matches = [
                {app-id = "^firefox$";}
                {app-id = "floorp";}
                {app-id = "^zen-browser$";}
                {app-id = "^brave$";}
                {app-id = "^chromium$";}
                {app-id = "^librewolf$";}
                {app-id = "^helium$";}
                {app-id = "^google-chrome$";}
              ];
            }
            # Code editors on workspace "code"
            {
              open-on-workspace = "code";
              open-maximized = true;
              matches = [
                {app-id = "^code$";}
                {app-id = "^VSCodium$";}
                {app-id = "^dev\\.zed\\.Zed$";}
                {app-id = "^neovide$";}
              ];
            }
            # Note apps on workspace "notes"
            {
              open-on-workspace = "notes";
              open-maximized = true;
              matches = [
                {app-id = "^obsidian$";}
                {app-id = "^logseq$";}
                {app-id = "^notion$";}
              ];
            }
            # Chat apps on workspace "chat"
            {
              open-on-workspace = "chat";
              matches = [
                {app-id = "^discord$";}
                {app-id = "^Discord$";}
                {app-id = "^slack$";}
                {app-id = "^element$";}
                {app-id = "^telegram$";}
                {app-id = "^BeeperTexts$";}
                {app-id = "^Beeper$";}
              ];
            }
            # Music apps on workspace "music"
            {
              open-on-workspace = "music";
              open-maximized = true;
              matches = [
                {app-id = "^spotify$";}
                {app-id = "^Spotify$";}
                {app-id = "^feishin$";}
                {app-id = "^sone$";}
              ];
            }
            # VLC - prevent oversized windows
            {
              matches = [
                {app-id = "^vlc$";}
                {app-id = "^org\\.videolan\\.VLC$";}
              ];
              open-maximized = false;
            }
            # Picture-in-picture windows with size constraint
            {
              open-floating = true;
              max-width = 600;
              max-height = 400;
              matches = [
                {
                  app-id = "^firefox$";
                  title = "^Picture-in-Picture$";
                }
                {
                  app-id = "^brave-browser$";
                  title = "^Picture-in-Picture$";
                }
                {
                  app-id = "^Vivaldi-stable$";
                  title = "^Picture-in-Picture$";
                }
                {
                  app-id = "^zen-(browser|beta)$";
                  title = "^Picture-in-Picture$";
                }
                {
                  title = "^Picture-in-Picture$";
                }
              ];
            }
            # Other floating windows
            {
              open-floating = true;
              matches = [
                {app-id = ".*float.*";}
                {app-id = "org\\.freedesktop\\.impl\\.portal\\.desktop\\..*";}
                {title = ".*float.*";}
                {title = "Extension: .*Bitwarden.*";}
                {app-id = "Rofi";}
                {app-id = "^org\\.kde\\.polkit-kde-authentication-agent-1$";}
                {
                  app-id = "^org\\.gnome\\.Nautilus$";
                  title = "^Open File$";
                }
                {
                  app-id = "^org\\.gnome\\.Nautilus$";
                  title = "^Select Export Location$";
                }
                {
                  app-id = "^python3$";
                  title = "^Buzz$";
                }
                {app-id = "^com\\.github\\.tenderowl\\.frog$";}
              ];
            }
            # Indicate screencasted windows with red colors
            {
              matches = [{is-window-cast-target = true;}];
              focus-ring = {
                active.color = "#ff6b7a";
                inactive.color = "#7d0d2d";
              };
              border.inactive.color = "#7d0d2d";
              shadow.color = "#7d0d2d70";
              tab-indicator = {
                active.color = "#ff6b7a";
                inactive.color = "#7d0d2d";
              };
            }
          ];

          # Overview mode settings
          overview = {
            zoom = 0.4;
            backdrop-color = "#222222";
          };

          # Block notifications from screencasts
          # layer-rules = [
          #   {
          #     matches = [
          #       {namespace = "^notifications$";}
          #     ];
          #     block-out-from = ["screencast"];
          #   }
          # ];
        };
      };

      # The pinned niri-flake predates press/release binds and the recent-windows
      # option, so append them to the generated config and re-validate.
      xdg.configFile.niri-config.source = lib.mkForce (
        pkgs.runCommand "niri-config.kdl" {
          config =
            (
              lib.replaceStrings ["binds {\n"] [
                (
                  "binds {\n"
                  + ''
                    Super+H {
                        press { spawn "pkill" "-USR2" "-n" "handy"; }
                        release { spawn "pkill" "-USR2" "-n" "handy"; }
                    }
                  ''
                )
              ]
              hm.programs.niri.finalConfig
            )
            + "\n"
            + ''
              recent-windows {
                  off
              }
            ''
            # The pinned niri-flake's settings schema has no block-out-from kind yet.
            + ''
              window-rule {
                  match app-id=r#"^(1Password|com\.onepassword\.OnePassword)$"#
                  match app-id=r#"^Beeper(Texts)?$"#
                  match title=r#"Extension: .*Bitwarden.*"#
                  block-out-from "screencast" kind="hide"
              }
            ''
            # Keep the pointer from leaving games that don't grab it themselves.
            + ''
              window-rule {
                  match app-id=r#"^steam_app_.*$"#
                  match app-id=r#"^gamescope$"#
                  grab-mouse-when-focused true
              }
            '';
          passAsFile = ["config"];
          nativeBuildInputs = [hm.programs.niri.package];
        } ''
          niri validate -c $configPath
          cp $configPath $out
        ''
      );
    };
  };
}
