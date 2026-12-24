{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  makeWrapper,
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
  stdenv.mkDerivation rec {
    pname = "tern";
    version = "1.0.3";
    # Build id from https://build.stencil.so/api/products/tern/versions/<version>/linux-x86_64
    buildId = "20261223-151650-8055aad";

    src = fetchurl {
      url = "https://build.stencil.so/d/tern/${buildId}/Tern-${version}-linux-x86_64.tar.gz";
      hash = "sha256-dzBIZretuffQHTKmGrN5k0pw3ziRYZDDbu/PblOnBJ0=";
    };

    nativeBuildInputs = [autoPatchelfHook makeWrapper];
    buildInputs = [openssl stdenv.cc.cc.lib];
    runtimeDependencies = [
      (lib.getLib wayland)
      (lib.getLib pipewire)
      (lib.getLib libxkbcommon)
      (lib.getLib libGL)
      (lib.getLib vulkan-loader)
      (lib.getLib webkitgtk_4_1)
    ];
    dontBuild = true;
    dontStrip = true;

    installPhase = ''
      runHook preInstall
      mkdir -p "$out/libexec/tern"
      cp tern "$out/libexec/tern/"
      # Native close confirmations and file dialogs require a Linux dialog helper.
      makeWrapper "$out/libexec/tern/tern" "$out/bin/tern" \
        --prefix GIO_EXTRA_MODULES : "${lib.getLib glib-networking}/lib/gio/modules" \
        --prefix PATH : "${lib.makeBinPath [profilingPerf zenity]}"
      runHook postInstall
    '';

    meta = {
      description = "Native terminal with persistent multiplexer sessions";
      homepage = "https://stencil.so/tern";
      license = lib.licenses.unfree;
      sourceProvenance = [lib.sourceTypes.binaryNativeCode];
      platforms = ["x86_64-linux"];
      mainProgram = "tern";
    };
  }
