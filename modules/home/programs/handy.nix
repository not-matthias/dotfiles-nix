{
  config,
  lib,
  options,
  pkgs,
  unstable,
  ...
}: let
  cfg = config.programs.handy;
  jsonFormat = pkgs.formats.json {};
in {
  options.programs.handy = {
    enable = lib.mkEnableOption "Handy offline speech-to-text";
    settings = lib.mkOption {
      inherit (jsonFormat) type;
      default = {};
      description = ''
        Keys merged into Handy's settings_store.json on activation. The file stays
        writable, so unlisted keys remain editable in the app. Never put API keys here.
      '';
    };
  };

  config = lib.mkIf cfg.enable (lib.mkMerge [
    {
      home.packages = [
        unstable.handy
        pkgs.wtype # Required for text input on Wayland
      ];

      programs.handy.settings = lib.mapAttrs (_: lib.mkDefault) {
        paste_method = "ctrl_v";
        keyboard_implementation = "none";
        update_checks_enabled = false; # Nix manages updates
        autostart_enabled = false; # Niri manages startup
      };

      # Handy rewrites the whole file on every settings change, so merge the pinned
      # keys into a writable copy instead of linking a read-only store file.
      # A running Handy keeps its in-memory settings until it restarts.
      home.activation.handySettings = lib.hm.dag.entryAfter ["writeBoundary"] ''
        target="${config.xdg.dataHome}/com.pais.handy/settings_store.json"
        if [ -f "$target" ] && [ -z "''${DRY_RUN:-}" ]; then
          temp="$target.tmp"
          if ${lib.getExe pkgs.jq} --slurpfile pinned ${jsonFormat.generate "handy-settings.json" cfg.settings} \
            '.settings *= $pinned[0]' "$target" > "$temp"; then
            chmod 0644 "$temp"
            mv -f "$temp" "$target"
          else
            rm -f "$temp"
            warnEcho "handy: could not merge pinned settings into $target"
          fi
        fi
      '';
    }
    (lib.optionalAttrs (options.programs ? niri) {
      programs.niri.settings = lib.mkIf config.programs.niri.enable {
        # Super+H push-to-talk is appended as raw KDL in
        # modules/system/desktop/niri/home/default.nix.
        spawn-at-startup = [
          {command = ["uwsm" "app" "--" "handy" "--start-hidden"];}
        ];
      };
    })
  ]);
}
