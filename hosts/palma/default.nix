{
  callPackage,
  coreutils,
  gnused,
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
  nixSettings = writeTextDir "main.lua" ''
    for key, value in pairs(${lib.generators.toLua {} config.koreader.settings}) do
        G_reader_settings:saveSetting(key, value)
    end
    return { disabled = true }
  '';

  plugins = runCommand "palma-koreader-plugins" {} (
    "mkdir $out\n"
    + lib.concatStrings (lib.mapAttrsToList (name: src: ''
      cp -r ${src} $out/${name}.koplugin
    '') (config.koreader.plugins // {nix-settings = nixSettings;}))
  );
in
  writeShellApplication {
    name = "palma";
    runtimeInputs = [
      coreutils
      gnused
      openssh
      rsync
    ];
    text = ''
      apps=(${lib.escapeShellArgs config.apps})
      termux_packages=(${lib.escapeShellArgs config.termux.packages})
      plugins=${plugins}
      boot_script=${./start-sshd}

      ${builtins.readFile ./palma.sh}
    '';
  }
