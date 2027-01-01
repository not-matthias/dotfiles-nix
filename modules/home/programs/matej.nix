{
  config,
  flakes,
  lib,
  pkgs,
  ...
}: {
  options.programs.matej.enable = lib.mkEnableOption "the matej desktop app";

  config = lib.mkIf config.programs.matej.enable {
    home.packages = [flakes.matej.packages.${pkgs.stdenv.hostPlatform.system}.app];
  };
}
