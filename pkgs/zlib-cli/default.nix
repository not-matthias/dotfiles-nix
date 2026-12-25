{
  lib,
  buildGoModule,
  fetchFromGitHub,
  installShellFiles,
}:
# Named zlib-cli because pkgs.zlib is the compression library.
buildGoModule rec {
  pname = "zlib-cli";
  version = "0.0.19";

  src = fetchFromGitHub {
    owner = "heartleo";
    repo = "zlib";
    tag = "v${version}";
    hash = "sha256-OLeYH3RXDFCOqmN2+CZFfsStEk+oRpWvKvUfURDdEaU=";
  };
  vendorHash = "sha256-UmHkKNBEf6Phjnd9UwU7kj31JPKtiqxUazQ6Fov+WXU=";

  # Upstream also loads .env from the current directory, so any directory could
  # set ZLIB_PROXY and SSL_CERT_FILE and intercept the Z-Library session.
  patches = [./ignore-working-dir-dotenv.patch];

  # The web UI is not built, so `zlib serve` exits with "web assets missing".
  subPackages = ["cmd/zlib"];
  env.CGO_ENABLED = 0;
  ldflags = [
    "-s"
    "-w"
    "-X github.com/heartleo/zlib/internal/zlib.Version=v${version}"
  ];

  checkPhase = ''
    runHook preCheck
    go test ./internal/cli ./internal/config
    runHook postCheck
  '';

  nativeBuildInputs = [installShellFiles];
  postInstall = ''
    installShellCompletion --cmd zlib \
      --bash <($out/bin/zlib completion bash) \
      --fish <($out/bin/zlib completion fish) \
      --zsh <($out/bin/zlib completion zsh)
  '';

  meta = {
    description = "Command-line and terminal client for Z-Library";
    homepage = "https://github.com/heartleo/zlib";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux;
    mainProgram = "zlib";
  };
}
