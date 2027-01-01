{
  unstable,
  flakes,
  ...
}: {
  nixpkgs.overlays = [
    (_self: _super: {
      pnpm_10 = unstable.pnpm_10;
      hokum = flakes.hokum.packages.${_super.stdenv.hostPlatform.system}.default;
    })
    (_self: super: {
      # 2026-10-24: Backport support for Determinate Nix's extended activity types.
      nix-output-monitor = super.nix-output-monitor.overrideAttrs (old: {
        patches = super.lib.unique ((old.patches or [])
          ++ [
            (super.fetchurl {
              url = "https://github.com/maralorn/nix-output-monitor/commit/3c2ae037013e840046ed9785c4da82aa1c628872.patch";
              hash = "sha256-BOrXCIn1DxhSUEPD7ccHbFn2IKTm2XCW5VQmVgZZ1qo=";
            })
          ]);
        patchFlags = ["-p2"];
      });
    })
    (_self: super: {
      # Stop extraction failures from registering truncated AppImages as valid outputs.
      appimageTools = super.appimageTools.override {
        runtimeShell = "${super.runtimeShell} -e";
      };
    })
    (_self: super: {
      kache = super.callPackage ../../pkgs/kache.nix {};
      paper-mono = super.callPackage ../../pkgs/paper-mono.nix {};
      binary-ninja = super.callPackage ../../pkgs/binary-ninja.nix {};
    })
    (_self: super: {
      choosr = super.callPackage ../../pkgs/choosr.nix {};
    })
    (_self: super: {
      aw-server-rust-bin = super.callPackage ../../pkgs/aw-server-rust.nix {};
    })
    (_self: super: {
      aw-watcher-niri = super.callPackage ../../pkgs/aw-watcher-niri {};
    })
    (_self: super: {
      aw-watcher-media-player = super.callPackage ../../pkgs/aw-watcher-media-player.nix {};
    })
    (_self: super: {
      binja-wasm = super.callPackage ../../pkgs/binja-wasm.nix {};
    })
    (_self: super: {
      binja-headless = super.callPackage ../../pkgs/binja-headless.nix {};
    })
    (_self: super: {
      binja-codemode-mcp = super.callPackage ../../pkgs/binja-codemode-mcp.nix {};
    })
    (_self: super: {
      detect-it-easy = super.callPackage ../../pkgs/detect-it-easy.nix {};
    })
    (_self: super: {
      lmstudio = super.callPackage ../../pkgs/lmstudio.nix {};
    })
    (_self: super: {
      openbot = super.callPackage ../../pkgs/openbot.nix {};
    })
    (_self: super: {
      feishin = super.callPackage ../../pkgs/feishin.nix {};
    })
    (_self: super: {
      navidrome = super.callPackage ../../pkgs/navidrome.nix {
        inherit (unstable) ffmpeg-headless;
      };
    })
    (_self: super: {
      solidtime-desktop = super.callPackage ../../pkgs/solidtime.nix {};
    })
    (_self: super: {
      vmprotect = super.callPackage ../../pkgs/vmprotect.nix {};
    })
    (_self: super: {
      ghidra-cli = super.callPackage ../../pkgs/ghidra-cli.nix {};
    })
    (_self: super: {
      radius2 = super.callPackage ../../pkgs/radius2.nix {};
    })
    (_self: super: {
      knife = super.callPackage ../../pkgs/knife.nix {};
    })
    (_self: super: {
      soulsync = super.callPackage ../../pkgs/soulsync.nix {};
    })
    (_self: super: {
      mcporter = super.callPackage ../../pkgs/mcporter.nix {};
    })
    (_self: super: {
      hermes-agent = super.callPackage ../../pkgs/hermes-agent.nix {};
    })
    (_self: super: {
      amp-cli = super.callPackage ../../pkgs/amp-cli.nix {};
    })
    (_self: super: {
      linear-cli = super.callPackage ../../pkgs/linear-cli.nix {};
    })
    (_self: super: {
      oh-my-pi = super.callPackage ../../pkgs/oh-my-pi.nix {};
    })
    (_self: super: {
      pi-native-agy = super.callPackage ../../pkgs/pi-native-agy.nix {};
    })
    (_self: super: {
      hushmic = super.callPackage ../../pkgs/hushmic.nix {};
    })
    (_self: super: {
      plannotator = super.callPackage ../../pkgs/plannotator.nix {};
    })
    (_self: super: {
      terminal-browser = super.callPackage ../../pkgs/terminal-browser.nix {};
    })
    (import ../../pkgs/ida-pro)
    (_self: super: {
      helix-file-watcher = super.callPackage ../../pkgs/helix-file-watcher.nix {};
    })
    (_self: super: {
      openclaw-desktop = super.callPackage ../../pkgs/openclaw.nix {};
    })
    (_self: super: {
      disktree = super.callPackage ../../pkgs/disktree.nix {};
    })
    (_self: super: {
      tern = super.callPackage ../../pkgs/tern.nix {};
    })
    (_self: super: {
      worktrunk = flakes.worktrunk.packages.${super.stdenv.hostPlatform.system}.default.overrideAttrs (old: {
        # Copy-on-write worktrees on ext4: not-matthias/worktrunk, branch copy-ignored-overlay.
        patches = (old.patches or []) ++ [../../pkgs/worktrunk-copy-ignored-overlay.patch];
      });
    })
    (_self: super: {
      # SHA-256 repositories (gitui-org/gitui#3001). Remove once a release after 0.28.1 is in nixpkgs.
      gitui = super.gitui.overrideAttrs {
        version = "0.28.1-unstable-2026-10-06";
        src = super.fetchFromGitHub {
          owner = "gitui-org";
          repo = "gitui";
          rev = "d7214eccb3cac52ce3f8d9ca18f218671821eeee";
          hash = "sha256-XC0KKIgrUgrV4sTRt15AUkTqE2LNyXpNeWCeXHnZZ9Y=";
        };
        cargoHash = "sha256-8QVst4B3ksKvLUG6br0Tx0hSSou4WUbzTX+Y1aXEyXI=";
        # nixpkgs builds libgit2 without SHA-256, so use the copy bundled with libgit2-sys.
        preBuild = "export LIBGIT2_NO_VENDOR=0";
      };
    })
    (_self: super: {
      horizon-launcher = super.callPackage ../../pkgs/horizon-launcher.nix {};
    })
    (_self: super: {
      slackcli = super.callPackage ../../pkgs/slackcli.nix {};
    })
    (_self: super: {
      beeper-cli = super.callPackage ../../pkgs/beeper-cli.nix {};
      beeper-server = super.callPackage ../../pkgs/beeper-server.nix {};
    })
    (_self: super: {
      env-redact = super.callPackage ../../pkgs/env-redact {};
    })
    (_self: super: {
      zlib-cli = super.callPackage ../../pkgs/zlib-cli {};
    })
  ];
}
