{
  config,
  pkgs,
  ...
}: {
  home.packages = with pkgs; [
    networkmanagerapplet
    blueman
    polkit_gnome
  ];

  programs.niri.settings.spawn-at-startup = [
    # `niri --session` exports the environment to systemd and D-Bus itself. Exporting it
    # here would let a nested niri replace the session's WAYLAND_DISPLAY.

    # Launch apps via 'uwsm app' to integrate with systemd session management
    {command = ["uwsm" "app" "--" "awww" "img" "${config.home.homeDirectory}/.wallpaper.png"];}
    {command = ["uwsm" "app" "--" "nm-applet" "--indicator"];}
    {command = ["uwsm" "app" "--" "blueman-applet"];}
    {command = ["uwsm" "app" "--" "${pkgs.polkit_gnome}/libexec/polkit-gnome-authentication-agent-1"];}
    {command = ["uwsm" "app" "--" "xwayland-satellite"];}
  ];
}
