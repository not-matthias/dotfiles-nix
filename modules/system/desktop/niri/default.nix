# https://github.com/Daru-san/SnowyDots/tree/master/modules/home/wayland/niri/config
{
  pkgs,
  lib,
  config,
  flakes,
  ...
}:
with lib; let
  cfg = config.desktop.niri;
in {
  imports = [./home/default.nix];

  options.desktop.niri = {
    enable = mkEnableOption "Enable Niri scrollable-tiling Wayland compositor";
    mainMonitor = mkOption {
      type = types.str;
      default = "DP-3";
      description = "Primary monitor output name (e.g. DP-3). Used by niri workspace rules and niri-organize.";
    };
    package = mkOption {
      type = types.package;
      default = flakes.niri.packages.${pkgs.stdenv.hostPlatform.system}.niri-unstable;
      example = flakes.niri.packages.${pkgs.stdenv.hostPlatform.system}.niri-unstable;
      description = "Which niri package to use (niri-stable or niri-unstable)";
    };
  };

  config = lib.mkIf cfg.enable {
    nix.settings = {
      substituters = ["https://niri.cachix.org"];
      trusted-public-keys = ["niri.cachix.org-1:Wv0OmO7PsuocRKzfDoJ3mulSl7Z6oezYhGhR+3W2964="];
    };
    nixpkgs.overlays = [
      flakes.niri.overlays.niri
      (_self: super: {
        niri = super.niri.overrideAttrs (old: {
          patches = (old.patches or []) ++ [./set-grayscale.patch];
        });
      })
    ];

    stylix.enable = true;
    # UWSM only starts sessions automatically after graphical.target is active.
    systemd.defaultUnit = "graphical.target";

    # Enable UWSM for proper systemd session management
    programs.uwsm = {
      enable = true;
      waylandCompositors.niri = {
        prettyName = "Niri";
        comment = "Niri - scrollable-tiling Wayland compositor";
        binPath = "${cfg.package}/bin/niri-session";
      };
    };

    # uwsm ships its units via systemd.packages into /etc/systemd/user, and they embed
    # store paths. switch-to-configuration restarts changed user units, so any uwsm bump
    # stops wayland-wm@, tearing down the live session and leaving an irreversible
    # wayland-session-shutdown.target job that makes the following starts fail with
    # "Transaction order is cyclic".
    # Upstream fix (nixpkgs#532275) is master-only; drop this on 26.11, except for
    # wayland-wm-app-daemon which upstream still misses.
    systemd.user.services =
      lib.genAttrs [
        "wayland-wm@"
        "wayland-session-bindpid@"
        "wayland-wm-app-daemon"
      ] (_: {
        restartIfChanged = false;
        # Declaring these units here would otherwise inject the NixOS default PATH,
        # clobbering the PATH uwsm imports into the user manager.
        enableDefaultPath = false;
      });

    # Essential Wayland environment setup
    # FIXME: Do we need this?
    programs.xwayland.enable = true;

    environment = {
      variables = {
        XDG_CURRENT_DESKTOP = lib.mkDefault "niri";
        XDG_SESSION_TYPE = lib.mkDefault "wayland";
        XDG_SESSION_DESKTOP = lib.mkDefault "niri";
      };

      sessionVariables = {
        CLUTTER_BACKEND = "wayland";
        GDK_BACKEND = "wayland,x11";
        MOZ_ENABLE_WAYLAND = "1";
        NIXOS_OZONE_WL = "1";
        QT_QPA_PLATFORM = "wayland;xcb";
        QT_WAYLAND_DISABLE_WINDOWDECORATION = "1";
        ELECTRON_OZONE_PLATFORM_HINT = "auto";
        DISPLAY = ":0";
      };

      # Essential packages for basic niri functionality
      systemPackages = with pkgs; [
        wl-clipboard # Wayland clipboard utilities
        wlr-randr # Display configuration
        wl-mirror # Screen mirroring (use with `wl-present mirror eDP-1`)
        alsa-utils # Volume control (provides amixer)
        brightnessctl # Brightness control
        playerctl # Media control
        # xdg-desktop-portal-gnome delegates FileChooser calls to Nautilus.
        nautilus
        nemo-with-extensions # File manager (Alt+E)
        xwayland-satellite # XWayland integration
      ];
    };

    # System services required for proper Wayland desktop functionality
    services = {
      libinput.enable = true;
      dbus.enable = true;
      gvfs.enable = true;
      upower.enable = true;
      gnome = {
        # Expose org.a11y.Bus for desktop accessibility clients such as OMP.
        at-spi2-core.enable = true;
        sushi.enable = true;
        gnome-keyring.enable = true;
      };
    };

    # XDG Desktop Portal configuration for app integration
    xdg = {
      autostart.enable = true;
      portal = {
        enable = true;
        wlr.enable = true;
        extraPortals = with pkgs; [
          xdg-desktop-portal-gtk
          xdg-desktop-portal-gnome
        ];
        config = {
          common.default = ["gtk" "gnome"];
          niri = {
            default = ["gnome" "gtk"];
            "org.freedesktop.impl.portal.FileChooser" = ["gtk"];
            "org.freedesktop.impl.portal.Print" = ["gtk"];
            "org.freedesktop.impl.portal.Screenshot" = ["gnome"];
          };
        };
      };
    };

    # Security services
    security = {
      polkit.enable = true;
      pam.services = {
        login.enableGnomeKeyring = true;
        swaylock = {
          text = ''
            auth include login
          '';
          enableGnomeKeyring = true;
        };
      };
    };

    # Power management
    systemd.sleep.settings.Sleep = {
      AllowSuspend = "yes";
      AllowHibernation = "no";
      AllowSuspendThenHibernate = "no";
      AllowHybridSleep = "yes";
    };
  };
}
