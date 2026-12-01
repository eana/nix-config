{
  description = "Nix flake configuration";

  inputs = {
    nixpkgs.url = "tarball+https://channels.nixos.org/nixos-unstable-small/nixexprs.tar.zst";

    disko.url = "github:nix-community/disko";

    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      inputs.nixpkgs-lib.url = "github:nix-community/nixpkgs.lib";
    };

    agenix = {
      url = "github:ryantm/agenix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixvim.url = "github:nix-community/nixvim";

    # Intentionally tracking unstable for nixbox (linux). macbox overrides
    # its pkgs via home-manager.useGlobalPkgs + extra arguments, so HM
    # version is decoupled from the nixpkgs used for packages.
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    homebrew-cask = {
      url = "github:homebrew/homebrew-cask";
      flake = false;
    };

    homebrew-core = {
      url = "github:homebrew/homebrew-core";
      flake = false;
    };

    nikitabobko-tap = {
      url = "github:nikitabobko/homebrew-tap";
      flake = false;
    };

    nix-darwin = {
      url = "github:nix-darwin/nix-darwin/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-homebrew.url = "github:zhaofengli/nix-homebrew";

    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    pyproject-build-systems = {
      url = "github:pyproject-nix/build-system-pkgs";
      inputs = {
        pyproject-nix.follows = "pyproject-nix";
        uv2nix.follows = "uv2nix";
        nixpkgs.follows = "nixpkgs";
      };
    };

    pyproject-nix = {
      url = "github:pyproject-nix/pyproject.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    uv2nix = {
      url = "github:pyproject-nix/uv2nix";
      inputs.pyproject-nix.follows = "pyproject-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    inputs@{
      flake-parts,
      ...
    }:
    let
      eana = import ./lib.nix { lib = inputs.nixpkgs.lib; };
      eanaLib = inputs.nixpkgs.lib.extend (_: _: { inherit eana; });
      homeModules = eana.modulesFromDir ./modules/common;
      homeModulesWithDefault = homeModules // {
        default = {
          imports = inputs.nixpkgs.lib.attrValues homeModules;
        };
      };
    in
    flake-parts.lib.mkFlake { inherit inputs; } {
      systems = [
        "x86_64-linux"
        "aarch64-darwin"
      ];

      imports = [
        flake-parts.flakeModules.partitions
        inputs.home-manager.flakeModules.default
        ./configurations/macbox/flake-module.nix
        ./configurations/nasbox/flake-module.nix
        ./configurations/nixbox/flake-module.nix
      ];

      # Keeps dev-only inputs (dev-flake) out of the main flake's eval/lock
      # closure; dev/flake.nix carries them instead.
      partitionedAttrs = {
        apps = "dev";
        checks = "dev";
        devShells = "dev";
        formatter = "dev";
        legacyPackages = "dev";
        packages = "dev";
      };

      partitions.dev = {
        extraInputsFlake = ./dev;
        module.imports = [ ./dev/flake-module.nix ];
      };

      _module.args.eanaLib = eanaLib;

      flake = {
        homeModules = homeModulesWithDefault;
        lib = eana;
      };
    };

  # nixConfig values must be literal strings: Nix does not evaluate
  # expressions here, so this cannot import nix/cache.nix directly.
  # Keep this in sync with nix/cache.nix (the canonical source used by
  # modules/shared/nix-cache.nix).
  nixConfig = {
    extra-substituters = "https://cache.nixos.org https://eana.cachix.org https://nix-community.cachix.org";
    extra-trusted-public-keys = "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY= eana.cachix.org-1:3sJHATrL9zjGFGZwAXpECSMR+Ql5k02GgdxfJyzHi84= nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs=";
  };
}
