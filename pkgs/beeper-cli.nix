{
  lib,
  stdenv,
  stdenvNoCC,
  fetchurl,
  patchelf,
  makeWrapper,
}:
stdenvNoCC.mkDerivation rec {
  pname = "beeper-cli";
  version = "0.6.10";

  src = fetchurl {
    url = "https://github.com/beeper/cli/releases/download/v${version}/beeper-cli-${version}-linux-x64.tar.gz";
    hash = "sha256-b9bTKd0RQHWfMOMpyzEkKbxejIwe1JhsTYiYb6bZ/WQ=";
  };

  sourceRoot = ".";

  dontStrip = true;
  # Bun standalone binary: only --set-interpreter keeps the appended JS intact.
  dontPatchELF = true;

  nativeBuildInputs = [patchelf makeWrapper];

  # Agents use this CLI too, so writing needs an explicit BEEPER_READONLY=0.
  # This prevents accidents only: the stored token can read and write.
  installPhase = ''
    runHook preInstall

    install -Dm755 bin/beeper "$out/libexec/beeper"
    patchelf --set-interpreter "$(cat ${stdenv.cc}/nix-support/dynamic-linker)" \
      "$out/libexec/beeper"
    makeWrapper "$out/libexec/beeper" "$out/bin/beeper" \
      --set-default BEEPER_READONLY 1

    runHook postInstall
  '';

  meta = {
    description = "Command line client for Beeper Desktop and Beeper Server";
    homepage = "https://github.com/beeper/cli";
    license = lib.licenses.mit;
    sourceProvenance = [lib.sourceTypes.binaryNativeCode];
    mainProgram = "beeper";
    platforms = ["x86_64-linux"];
  };
}
