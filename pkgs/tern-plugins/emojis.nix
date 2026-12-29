{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
  bun,
  python3,
}:
stdenvNoCC.mkDerivation {
  pname = "tern-emojis";
  version = "0.1.0-unstable-2026-12-25";

  src = fetchFromGitHub {
    owner = "spiwar";
    repo = "tern-emojis";
    rev = "f4045c4261af811125016d575f2517692b05fd0e";
    hash = "sha256-4BEUY+N3ShPxJfDT1hydQ6gpXIk5/J+imRaCMiDFX00=";
  };

  # The plugin runs Bun in the project directory of every wrapped chat. By default Bun
  # runs that directory's bunfig.toml preloads, resolves the entry script through its
  # tsconfig.json paths, and loads its .env, so opening a chat in an untrusted repository
  # would run its code. The flags prevent that.
  postPatch = ''
    echo '{}' > tsconfig.empty.json
    substituteInPlace host.luau \
      --replace-fail '{ "run", launcher, "--", program }' \
        "{ \"--config=/dev/null\", \"--no-env-file\", \"--tsconfig-override=$out/tsconfig.empty.json\", launcher, \"--\", program }" \
      --replace-fail 'args[2] ~= launcher' 'args[4] ~= launcher' \
      --replace-fail 'local bun = findBun()' 'local bun = "${lib.getExe bun}"' \
      --replace-fail '(windows and "python" or "python3")' '"${lib.getExe python3}"'
    substituteInPlace src/transport.ts \
      --replace-fail "['python3']" "['${lib.getExe python3}']"
    for shim in shims/omp shims/tern src/adapter-shims/{agy/agy,bun/bun,node/node}; do
      substituteInPlace "$shim" --replace-fail '" run "' \
        "\" --config=/dev/null --no-env-file --tsconfig-override=$out/tsconfig.empty.json \""
      chmod +x "$shim"
    done
  '';

  dontConfigure = true;
  dontBuild = true;
  dontFixup = true;

  installPhase = ''
    runHook preInstall
    mkdir -p $out
    cp -r plugin.toml host.luau window.luau picker.css package.json tsconfig.empty.json shims src THIRD-PARTY-NOTICES $out/
    runHook postInstall
  '';

  meta = {
    description = "Custom emoji packs for Tern chats";
    homepage = "https://github.com/spiwar/tern-emojis";
    platforms = lib.platforms.linux;
  };
}
