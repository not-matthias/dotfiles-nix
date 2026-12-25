{
  lib,
  stdenv,
  fetchurl,
  callPackage,
  gnutar,
  gzip,
  writeShellScriptBin,
  perf,
  openssl,
  wayland,
  pipewire,
  libxkbcommon,
  libGL,
  vulkan-loader,
  webkitgtk_4_1,
  glib-networking,
  zenity,
}: let
  version = "1.0.3";
  # Build id from https://build.stencil.so/api/products/tern/versions/<version>/linux-x86_64
  buildId = "20261223-151650-8055aad";

  src = fetchurl {
    url = "https://build.stencil.so/d/tern/${buildId}/Tern-${version}-linux-x86_64.tar.gz";
    hash = "sha256-dzBIZretuffQHTKmGrN5k0pw3ziRYZDDbu/PblOnBJ0=";
  };

  # Bound perf's per-CPU buffers independently of the host's perf_event_mlock_kb.
  perfMmapPages = 1024;
  profilingPerf = writeShellScriptBin "perf" ''
    if [ "''${1-}" = record ]; then
      shift
      set -- record --mmap-pages=${toString perfMmapPages} "$@"
    fi
    exec ${lib.getExe perf} "$@"
  '';
in
  callPackage ./self-updating.nix {} {
    pname = "tern";
    inherit version;
    mainProgram = "tern";
    seed = "${lib.getExe gnutar} --use-compress-program=${lib.getExe gzip} -xOf ${src} tern/tern";
    directory = ".local/opt/tern";

    # Native close confirmations and file dialogs require a Linux dialog helper.
    environment = ''
      export GIO_EXTRA_MODULES="${lib.getLib glib-networking}/lib/gio/modules''${GIO_EXTRA_MODULES:+:$GIO_EXTRA_MODULES}"
      export PATH="${lib.makeBinPath [profilingPerf zenity]}:$PATH"
    '';

    passthru = {
      inherit src;
      # Loaded through nix-ld. LD_LIBRARY_PATH would leak into every shell Tern starts.
      runtimeLibraries = [
        openssl
        stdenv.cc.cc.lib
        wayland
        pipewire
        libxkbcommon
        libGL
        vulkan-loader
        webkitgtk_4_1
      ];
    };

    meta = {
      description = "Native terminal with persistent multiplexer sessions";
      homepage = "https://stencil.so/tern";
      license = lib.licenses.unfree;
      sourceProvenance = [lib.sourceTypes.binaryNativeCode];
      platforms = ["x86_64-linux"];
    };
  }
