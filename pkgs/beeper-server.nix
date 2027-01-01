{
  lib,
  stdenv,
  stdenvNoCC,
  fetchurl,
  patchelf,
  makeWrapper,
}:
stdenvNoCC.mkDerivation rec {
  pname = "beeper-server";
  version = "4.3.462";

  # Newest version: https://api.beeper.com/desktop/update-feed.json?bundleID=com.automattic.beeper.server&platform=linux&channel=stable&arch=x64
  src = fetchurl {
    url = "https://beeper-desktop.download.beeper.com/builds/beeper-server-${version}-linux-x64.tar.gz";
    hash = "sha256-qtF49Ss8n7YXl5TUdSZBAklOw1P1NhctvOB26B+r9vk=";
  };

  dontStrip = true;
  # Node single executable with an embedded app: change only the interpreter.
  dontPatchELF = true;

  nativeBuildInputs = [patchelf makeWrapper];

  installPhase = ''
    runHook preInstall

    install -Dm755 beeper-server "$out/libexec/beeper-server"
    patchelf --set-interpreter "$(cat ${stdenv.cc}/nix-support/dynamic-linker)" \
      "$out/libexec/beeper-server"
    makeWrapper "$out/libexec/beeper-server" "$out/bin/beeper-server" \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath [stdenv.cc.cc.lib]}

    runHook postInstall
  '';

  meta = {
    description = "Headless Beeper client with a local HTTP API";
    homepage = "https://developers.beeper.com/desktop-api";
    license = lib.licenses.unfree;
    sourceProvenance = [lib.sourceTypes.binaryNativeCode];
    mainProgram = "beeper-server";
    platforms = ["x86_64-linux"];
  };
}
