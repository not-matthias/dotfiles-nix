---
name: nix-package
description: "Use when adding, updating, or debugging a Nix package in dotfiles-nix: fetchers, hash mismatches, overlays, AppImages, prebuilt binaries, missing libraries or RPATH errors, and runtime wrappers."
license: MIT
---

# Nix package creation and debugging

## Choose the workflow

Inspect the real source or release first: `file`, `tar tzf`, `ldd`, `objdump -p`. Never guess layout or dependencies.

- **Raw ELF, flat tarball, Bun executable, AppImage, Qt GUI, or source tree needing writable user state:** [references/prebuilt-artifacts.md](references/prebuilt-artifacts.md).
- **Prebuilt ELF fails at runtime after `patchELF`, especially `dlopen`-loaded libraries:** [references/elf-rpath.md](references/elf-rpath.md)
- **Normal source package:** workflow below

Prebuilt references cover immutable store packages only. Do not silently substitute them for self-updating foreign binaries or a `nix-ld` workflow.

## Rapid prototyping

Before writing a full derivation:

```bash
nix-shell -p openssl pkg-config gnumake
nix-shell -p ldd --run "ldd ./my-binary"
nix-shell -p nix-init --run "nix-init https://github.com/user/repo"
```

`nix-init` output is a draft. Check fetcher, metadata, install layout, runtime dependencies.

## Generic source package

`pkgs/<name>.nix` or `pkgs/<name>/default.nix`:

```nix
{lib, stdenv, fetchFromGitHub, cmake, ...}:
stdenv.mkDerivation rec {
  pname = "my-tool";
  version = "1.2.3";
  src = fetchFromGitHub {
    owner = "org";
    repo = "repo";
    rev = "v${version}";
    hash = "sha256-...";
  };
  nativeBuildInputs = [cmake];
  meta = {
    description = "My tool";
    homepage = "https://github.com/org/repo";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux;
    mainProgram = pname;
  };
}
```

- URL or tarball: `fetchurl`, install the program under `$out/bin`.
- AppImage: follow extraction and desktop-entry steps in the reference. Do not guess filenames.

## Hashes and version updates

Release asset:

```bash
curl -fsSL -o /tmp/artifact.tar.gz <release-url>
nix hash file /tmp/artifact.tar.gz
```

Unpacked GitHub source archive:

```bash
nix-prefetch-url --unpack <url> | xargs -I{} nix hash to-sri --type sha256 {}
```

- Drafting: use a placeholder SRI hash, copy the real one from Nix's mismatch error. Prefer a published checksum.
- Updating: inspect upstream changes first.
  - Electron app: may need new `electron_NN`.
  - Build dependency removed: remove its hooks and inputs.
  - Source path changed: update `substituteInPlace` targets.

## Overlay and host installation

Register in `modules/overlays/pkgs.nix`:

```nix
(_self: super: {
  my-app = super.callPackage ../../pkgs/my-app.nix {};
  # A directory package uses ../../pkgs/my-app instead.
})
```

Then install:

```nix
home.packages = with pkgs; [my-app];
# or:
environment.systemPackages = with pkgs; [my-app];
```

- Overlay alone installs nothing and creates no flake output.
- Stage new `pkgs/<name>.nix` files, else flakes cannot see them. Dirty edits to tracked files are visible.

## Debugging

Evaluation failures:

```bash
sudo nixos-rebuild build --flake .#framework --show-trace
sudo nixos-rebuild build --flake .#framework --option eval-cache false
```

- `attribute 'X' missing`: check overlay registration and `callPackage` arguments.
- `infinite recursion`: use `super`, not `self`, in the overlay.
- `cannot coerce X to string`: check the value's type and string context.

Package-only build. `nix build -f` does not work for derivations with arguments:

```bash
nix build --impure --expr \
  'let pkgs = import <nixpkgs> {}; in pkgs.callPackage ./pkgs/<name>.nix {}'
```

- Missing library: `buildInputs`. Missing build tool: `nativeBuildInputs`.
- Broken RPATH after fixup: [references/elf-rpath.md](references/elf-rpath.md), not arbitrary `LD_LIBRARY_PATH`.

## Unstable packages

```nix
{pkgs-unstable, ...}: {
  home.packages = [pkgs-unstable.some-package];
}
```

## Completion checklist

- [ ] Source layout, link dependencies, license inspected
- [ ] `pkgs/<name>.nix` has real hash, and `meta.mainProgram` where applicable
- [ ] Overlay entry points to package
- [ ] Package in `home.packages` or `environment.systemPackages`
- [ ] Prebuilt handling follows its reference
