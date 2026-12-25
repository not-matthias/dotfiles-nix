{
  callPackage,
  gnugrep,
  lib,
  openssh,
  rsync,
  runCommand,
  writeShellApplication,
  writeTextDir,
}: let
  config = callPackage ./config.nix {};

  # KOReader rewrites settings.reader.lua while it runs, so a plugin sets the
  # keys from inside. The F-Droid build does not run user patches.
  nix-settings = writeTextDir "main.lua" ''
    for key, value in pairs(${lib.generators.toLua {} config.koreader.settings}) do
        G_reader_settings:saveSetting(key, value)
    end
    return { disabled = true }
  '';

  plugins = runCommand "palma-koreader-plugins" {} (
    "mkdir $out\n"
    + lib.concatStrings (lib.mapAttrsToList (name: src: ''
      cp -r ${src} $out/${name}.koplugin
    '') (config.koreader.plugins // {inherit nix-settings;}))
  );
in
  writeShellApplication {
    name = "palma";
    runtimeInputs = [
      gnugrep
      openssh
      rsync
    ];
    text = ''
      backup="''${XDG_DATA_HOME:-$HOME/.local/share}/palma"
      shared=palma:storage/shared

      # Files that changed on the Palma since the last backup move to old/.
      pull() {
        umask 077
        local options=(-rt --mkpath --modify-window=2 --backup --backup-dir="$backup/old/$(date +%Y-%m-%dT%H%M%S)")
        rsync "''${options[@]}" --exclude={/cache/,/help/,/ota/} "$shared/koreader/" "$backup/koreader/"
        rsync "''${options[@]}" --prune-empty-dirs --include='*/' --include='*.sdr/**' --exclude='*' \
          "$shared/Books/" "$backup/highlights/"
      }

      # Store files are dated 1970 and read-only: compare content, keep files writable.
      push() {
        rsync -rc --mkpath --chmod=u+w --itemize-changes --delete "$@" ${plugins}/ "$shared/koreader/plugins/"
        rsync -c --mkpath --perms --chmod=700 --itemize-changes "$@" ${./start-sshd} palma:.termux/boot/start-sshd
        rsync -c --mkpath --perms --chmod=700 --itemize-changes "$@" ${./start-sshd} palma:.shortcuts/tasks/start-sshd
      }

      case "''${1:-}" in
      diff)
        installed=$(ssh palma pm list packages)
        for app in ${lib.escapeShellArgs config.apps}; do
          grep -qxF "package:$app" <<<"$installed" || echo "missing app: $app"
        done
        push --dry-run
        ;;
      pull) pull ;;
      push)
        pull
        push
        ;;
      *)
        echo "Usage: palma diff|pull|push (close KOReader before push)" >&2
        exit 1
        ;;
      esac
    '';
  }
