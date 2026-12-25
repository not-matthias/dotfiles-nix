# Launcher for an upstream binary that updates itself in place.
#
# A store path is read-only, so the program runs from a copy under $HOME. The
# pinned release only seeds that copy on first launch; the program's own updater
# owns it afterwards. The copy stays unpatched because updates replace it with
# another upstream binary, so programs.nix-ld must be enabled.
{
  lib,
  runtimeShell,
  coreutils,
  writeTextFile,
}: {
  pname,
  version,
  mainProgram,
  # Shell command that writes the seed binary to stdout.
  seed,
  # Install directory, relative to $HOME.
  directory,
  # Shell lines that set up the program's environment.
  environment ? "",
  passthru ? {},
  meta ? {},
}:
writeTextFile {
  name = "${pname}-${version}";
  executable = true;
  destination = "/bin/${mainProgram}";
  derivationArgs = {inherit pname version passthru;};
  meta = meta // {inherit mainProgram;};
  text = ''
    #!${runtimeShell}
    set -eu
    directory="$HOME/"${lib.escapeShellArg directory}
    program="$directory/${mainProgram}"

    if [ ! -x "$program" ]; then
      ${coreutils}/bin/mkdir -p "$directory"
      temp="$(${coreutils}/bin/mktemp "$directory/.${mainProgram}.XXXXXX")"
      trap '${coreutils}/bin/rm -f "$temp"' EXIT
      ${seed} > "$temp"
      ${coreutils}/bin/chmod 755 "$temp"
      ${coreutils}/bin/mv -f "$temp" "$program"
      trap - EXIT
    fi

    ${environment}
    exec "$program" "$@"
  '';
}
