{
  lib,
  stdenv,
  rustPlatform,
  fetchFromGitHub,
  pkg-config,
  sqlite,
}:
rustPlatform.buildRustPackage {
  pname = "pi-native-agy";
  version = "0.1.0-unstable-2026-12-23";

  src = fetchFromGitHub {
    owner = "DeprecatedLuke";
    repo = "pi-native-agy";
    rev = "247134847eb18848d67b087ea6b3e905e2ef94c1";
    hash = "sha256-jiZBEyLTU6+AjYZEQ7eDyxDglmoPuyGZ/gtxcf5JF04=";
  };

  cargoHash = "sha256-CmZWXPCxwa1PBXatM9PKAvoPpRM8GPu/scahx/uD+dk=";
  cargoBuildFlags = ["--workspace"];

  # The locked libsqlite3-sys bundles a SQLite affected by CVE-2026-119375.
  nativeBuildInputs = [pkg-config];
  buildInputs = [sqlite];
  env.LIBSQLITE3_SYS_USE_PKG_CONFIG = "1";

  # The integration tests need the agy CLI.
  doCheck = false;

  # The plugin looks for the addon in ../target/release and for the helper beside it.
  installPhase = ''
    runHook preInstall
    release=target/${stdenv.hostPlatform.rust.rustcTarget}/release
    install -Dm755 $release/libpi_native_agy_addon.so $out/target/release/pi-native-agy.node
    install -Dm755 $release/pi-native-agy-mcp -t $out/target/release
    install -Dm644 plugin/{package.json,index.ts,native.ts,client.ts,catalog.ts} -t $out/plugin
    # omp discovers extensions in ~/.omp/agent/extensions by a root package.json.
    printf '{"omp":{"extensions":["./plugin/index.ts"]}}\n' > $out/package.json
    runHook postInstall
  '';

  meta = {
    description = "omp plugin that runs Antigravity CLI models through an in-process Rust addon";
    homepage = "https://github.com/DeprecatedLuke/pi-native-agy";
    platforms = lib.platforms.linux;
  };
}
