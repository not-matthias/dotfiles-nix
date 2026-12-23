{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  makeWrapper,
  libxkbcommon,
  libxcb,
  systemdLibs,
  vulkan-loader,
  wayland,
  libGL,
}: let
  runtimeLibs = [libxkbcommon libxcb systemdLibs vulkan-loader wayland libGL];
in
  stdenv.mkDerivation rec {
    pname = "horizon-launcher";
    version = "0.2.111";

    src = fetchurl {
      url = "https://github.com/horizon-rust/horizon/releases/download/launcher%40${version}/horizon-launcher-linux-x86_64.tar.gz";
      hash = "sha256-h9hGuApIF+aFSCNNfMGUS4j78foRxyQ+svtbmY7TmyE=";
    };

    sourceRoot = ".";
    nativeBuildInputs = [autoPatchelfHook makeWrapper];
    buildInputs = [stdenv.cc.cc.lib] ++ runtimeLibs;

    installPhase = ''
      runHook preInstall
      install -Dm755 horizon-launcher $out/bin/horizon-launcher
      wrapProgram $out/bin/horizon-launcher \
        --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath runtimeLibs}
      runHook postInstall
    '';

    meta = {
      description = "Launcher for Horizon, Minecraft Java Edition rewritten in Rust";
      homepage = "https://playhorizon.dev/";
      license = lib.licenses.unfree;
      platforms = ["x86_64-linux"];
      mainProgram = "horizon-launcher";
    };
  }
