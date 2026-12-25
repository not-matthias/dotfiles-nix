{
  lib,
  stdenv,
  fetchurl,
  callPackage,
  coreutils,
  alsa-lib,
  libpulseaudio,
}: let
  version = "19.8.14";
  # Standalone `bun build --compile` binary that bundles its own Bun runtime,
  # so it sidesteps the nixpkgs Bun version (the npm/source install of `omp`
  # refuses to start when the system Bun is older than its MIN_BUN_VERSION).
  src = fetchurl {
    url = "https://github.com/can1357/oh-my-pi/releases/download/v${version}/omp-linux-x64";
    hash = "sha256-kTg8rJvuYP9cTIQ0pBIXZoKMSx4mOcXvTgqFY3xqclo=";
  };
in
  callPackage ./self-updating.nix {} {
    pname = "oh-my-pi";
    inherit version;
    mainProgram = "omp";
    seed = "${coreutils}/bin/cat ${src}";
    directory = ".local/share/oh-my-pi/bin";

    # The updater replaces the first `omp` on PATH, which has to be the writable
    # copy rather than this launcher.
    #
    # ONNX inference workers load prebuilt native addons from the user cache.
    # Their dependencies are not covered by the bundled binary's RPATH, so OMP
    # needs the Nix C++ library path when it constructs those worker environments.
    # Audio backends are loaded dynamically at runtime.
    environment = ''
      export PATH="$directory:$PATH"
      export OMP_NATIVE_LIBRARY_PATH="''${OMP_NATIVE_LIBRARY_PATH-${lib.makeLibraryPath [stdenv.cc.cc.lib]}}"
      export LD_LIBRARY_PATH="${lib.makeLibraryPath [alsa-lib libpulseaudio]}''${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
    '';

    passthru = {inherit src;};

    meta = {
      description = "Coding agent CLI with read, bash, edit, write tools and session management (oh-my-pi)";
      homepage = "https://omp.sh";
      downloadPage = "https://github.com/can1357/oh-my-pi/releases";
      license = lib.licenses.mit;
      sourceProvenance = [lib.sourceTypes.binaryNativeCode];
      platforms = ["x86_64-linux"];
    };
  }
