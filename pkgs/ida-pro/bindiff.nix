{
  pkgs,
  lib,
  ...
}: let
  version = "release-20261102-1";
  idaVersion = "9.4";
  platform = "x86_64-Linux-built_on_Ubuntu_22.04";

  bindiffSrc = pkgs.fetchurl {
    url = "https://github.com/Lil-Ran/build-bindiff-for-ida-9/releases/download/${version}/IDA_${idaVersion}-BinDiff-${platform}.zip";
    hash = "sha256-AbYjISfQJDOMJ1w7Xlg9eZkan5HNY6Q5IKQbUZhPMv0=";
  };

  binexportSrc = pkgs.fetchurl {
    url = "https://github.com/Lil-Ran/build-bindiff-for-ida-9/releases/download/${version}/IDA_${idaVersion}-BinExport-${platform}.zip";
    hash = "sha256-2tm9fgUHNdNUQHJGoxYjA9jfcpG69ujo5tlrJsrRNJY=";
  };
in
  pkgs.stdenv.mkDerivation {
    pname = "bindiff-ida";
    inherit version;

    dontUnpack = true;

    nativeBuildInputs = [pkgs.unzip pkgs.patchelf];

    installPhase = ''
      runHook preInstall

      mkdir -p $out/plugins

      unzip ${bindiffSrc} -d bindiff
      unzip ${binexportSrc} -d binexport

      cp bindiff/ida/bindiff8_ida.so $out/plugins/
      cp binexport/ida/binexport12_ida.so $out/plugins/

      # Set RPATH so the plugins find libida64.so in the parent directory
      # (IDA's install dir) at runtime.
      for f in $out/plugins/*.so; do
        patchelf --set-rpath '$ORIGIN/..' "$f"
      done

      runHook postInstall
    '';

    meta = with lib; {
      description = "BinDiff and BinExport IDA Pro 9.x plugins";
      homepage = "https://github.com/Lil-Ran/build-bindiff-for-ida-9";
      license = licenses.asl20;
      platforms = ["x86_64-linux"];
    };
  }
