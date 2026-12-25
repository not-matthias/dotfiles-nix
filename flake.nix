{
  description = "Home Manager configuration";

  nixConfig = {
    extra-substituters = [
      "https://install.determinate.systems"
      "https://devenv.cachix.org"
      "https://helix.cachix.org"
      "https://vicinae.cachix.org"
    ];
    extra-trusted-public-keys = [
      "cache.flakehub.com-3:hJuILl5sVK4iKm86JzgdXW12Y2Hwd5G07qKtHTOcDCM="
      "devenv.cachix.org-1:w1cLUi8dv3hnoSPGAuibQv+f9TZLr6cv/Hm9XgU50cw="
      "helix.cachix.org-1:ejp9KQpR1FBI2onstMQ34yogDm4OgU2ru6lIwPvuCVs="
      "vicinae.cachix.org-1:1kDrfienkGHPYbkpNj1mWTr7Fm1+zcenzgTizIcI3oc="
    ];
  };

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";
    nixpkgs-service-updates.url = "github:NixOS/nixpkgs/b49459c9568e003611b2bc50d1f43b5bb2d4d6d2";
    backhub = {
      url = "git+https://github.com/not-matthias/backhub.git";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nurpkgs.url = "github:nix-community/NUR";
    nixos-hardware.url = "github:NixOS/nixos-hardware/master";
    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    arion = {
      url = "github:hercules-ci/arion";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixvim = {
      url = "github:nix-community/nixvim/nixos-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    agenix = {
      url = "github:ryantm/agenix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
    helium = {
      url = "github:cjavad/nixpille-helium";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    determinate = {
      url = "https://flakehub.com/f/DeterminateSystems/determinate/*";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    niri.url = "github:sodiboo/niri-flake";
    vicinae.url = "github:vicinaehq/vicinae";
    hokum = {
      url = "github:anomalyco/hokum/f30af6ae2762bf9a3b41b9cbccac6e01cbed08ab";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
    stylix = {
      url = "github:nix-community/stylix/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    spicetify-nix = {
      url = "github:Gerg-L/spicetify-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-webapps.url = "github:TLATER/nix-webapps?ref=tlater/idiomatic-flake";
    # devenv 2.0+ removed devenv-tasks (uses `devenv tasks` subcommand), resolving
    # the recompilation issue that motivated the old v1.7 pin.
    # See: https://github.com/cachix/devenv/issues/1865
    devenv.url = "github:cachix/devenv/v2.4.0";

    auto-cpufreq = {
      url = "github:AdnanHodzic/auto-cpufreq";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    hera = {
      url = "git+https://github.com/heraeyes/platform?ref=main";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    vimhx = {
      url = "github:mattwparas/vim.hx";
      flake = false;
    };
    steel-pty = {
      url = "github:mattwparas/steel-pty/4d41b6988107b50777d87e587fba7b6b272f069e";
      flake = false;
    };
    wakatimehx = {
      url = "github:Xerxes-2/wakatime.hx";
      flake = false;
    };
    foresthx = {
      url = "github:Ra77a3l3-jar/forest.hx";
      flake = false;
    };
    notifyhx = {
      url = "github:chuwy/notify.hx";
      flake = false;
    };
    glyphhx = {
      url = "github:Ra77a3l3-jar/glyph.hx";
      flake = false;
    };
    microscopehx = {
      url = "github:chuwy/microscope.hx/7fe4e60f0c4fb715118591c71ed0a82b111f07a8";
      flake = false;
    };
    omp-autoresearch = {
      url = "git+https://github.com/not-matthias/omp-autoresearch.git";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    taskwarrior-web = {
      url = "git+https://github.com/not-matthias/taskwarrior-web.git";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    language-study = {
      url = "git+https://github.com/not-matthias/language-study.git";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    self-bot = {
      url = "git+https://github.com/not-matthias/self-bot.git";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    timeguard = {
      url = "git+ssh://git@github.com/not-matthias/timeguard.git";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    win11-kvm.url = "git+ssh://git@github.com/not-matthias/win11-kvm.git?ref=feat/vfio-timing-port";
    # Fork with `step.copy-ignored.overlay`, for copy-on-write worktrees on ext4.
    worktrunk = {
      url = "github:not-matthias/worktrunk/copy-ignored-overlay";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
  };

  outputs = {
    nixpkgs,
    nixpkgs-unstable,
    nurpkgs,
    home-manager,
    nixvim,
    nixos-hardware,
    arion,
    agenix,
    stylix,
    niri,
    nix-webapps,
    ...
  } @ flakes: let
    user = "not-matthias";
  in {
    nixosConfigurations = (
      import ./hosts {
        inherit (nixpkgs) lib;
        inherit flakes nixpkgs nixpkgs-unstable nurpkgs home-manager user nixvim nixos-hardware arion agenix stylix niri nix-webapps;
      }
    );

    homeConfigurations."${user}@jetson" = let
      system = "aarch64-linux";
      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfree = true;
      };
      unstable = import nixpkgs-unstable {
        inherit system;
        config.allowUnfree = true;
      };
    in
      home-manager.lib.homeManagerConfiguration {
        inherit pkgs;
        extraSpecialArgs = {
          inherit user unstable nixvim flakes;
        };
        modules = [
          ./hosts/jetson/home.nix
          nixvim.homeModules.nixvim
        ];
      };
  };
}
