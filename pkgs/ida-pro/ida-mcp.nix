{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
}:
stdenvNoCC.mkDerivation {
  pname = "ida-mcp";
  version = "20261207.0.1";

  src = fetchFromGitHub {
    owner = "HexRaysSA";
    repo = "ida-mcp";
    rev = "v20261207.0.1";
    hash = "sha256-eQ738MFGY6aPcU0fSDH4SDR9GqAKCEKAR3j9JASxAN0=";
  };

  dontBuild = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out/plugins
    cp ida_mcp_plugin.py $out/plugins/
    cp -r ida_mcp $out/plugins/

    runHook postInstall
  '';

  meta = with lib; {
    description = "Official Hex-Rays IDA MCP plugin";
    homepage = "https://github.com/HexRaysSA/ida-mcp";
    license = licenses.mit;
    platforms = platforms.linux;
  };
}
