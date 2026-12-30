{ eanaLib, inputs, ... }:
let
  # HACK: atuin e2e test hangs on unsandboxed darwin builds. Fixed upstream in
  # NixOS/nixpkgs 34f4a531e8fb (PR #574509), not yet in the pinned channel.
  # TODO: remove once the pinned nixpkgs contains 34f4a531e8fb.
  workaroundForAtuinDarwinCheck = _: prev: {
    atuin = prev.atuin.overrideAttrs (_: {
      doCheck = false;
    });
  };

  # HACK: microsoft-gsl (pulled in by telegram-desktop) fails to build its
  # tests under clang 23: new -Wlifetime-safety-intra-tu-* warnings plus
  # -Werror. Tests compile in buildPhase, so doCheck alone is not enough.
  # Package is header-only, so skipping tests leaves the headers unchanged.
  # TODO: remove once nixpkgs microsoft-gsl builds with clang 23.
  workaroundMicrosoftGslClang23 = _: prev: {
    microsoft-gsl = prev.microsoft-gsl.overrideAttrs (old: {
      doCheck = false;
      cmakeFlags = (old.cmakeFlags or [ ]) ++ [ "-DGSL_TEST=OFF" ];
    });
  };

  # HACK: gfxstream (podman -> krunkit -> libkrun-efi -> rutabaga_gfx) fails
  # under clang 23, which makes -Wincompatible-pointer-types an error by
  # default (MacNative.m passes IOSurfaceRef * as IOSurfaceRef). Restores the
  # pre-clang-23 behavior of a warning; the code is compiled unchanged.
  # TODO: remove once nixpkgs gfxstream builds with clang 23.
  workaroundGfxstreamClang23 = _: prev: {
    gfxstream = prev.gfxstream.overrideAttrs (old: {
      env = (old.env or { }) // {
        NIX_CFLAGS_COMPILE = toString [
          (old.env.NIX_CFLAGS_COMPILE or "")
          "-Wno-error=incompatible-pointer-types"
        ];
      };
    });
  };

  # HACK: romkatv_libgit2 (gitstatus -> powerlevel10k) fails under clang 23,
  # same -Wincompatible-pointer-types error as gfxstream (config_file.c
  # __atomic_store). The fork is built inside gitstatus via callPackage, so a
  # patched libgit2 is injected there only, keeping top-level libgit2 cached.
  # TODO: remove once nixpkgs gitstatus builds with clang 23.
  workaroundGitstatusClang23 = final: prev: {
    gitstatus = prev.gitstatus.override {
      callPackage =
        fn: args:
        final.callPackage fn (
          args
          // {
            libgit2 = prev.libgit2.overrideAttrs (old: {
              env = (old.env or { }) // {
                NIX_CFLAGS_COMPILE = toString [
                  (old.env.NIX_CFLAGS_COMPILE or "")
                  "-Wno-error=incompatible-pointer-types"
                ];
              };
            });
          }
        );
    };
  };

  mkDarwin =
    {
      hostName,
      person,
    }:
    inputs.nix-darwin.lib.darwinSystem {
      pkgs = import inputs.nixpkgs {
        system = "aarch64-darwin";
        config.allowUnfree = true;
        overlays = [
          workaroundForAtuinDarwinCheck
          workaroundMicrosoftGslClang23
          workaroundGfxstreamClang23
          workaroundGitstatusClang23
        ];
      };

      modules = [
        ../../hosts/darwin/default.nix
        inputs.agenix.nixosModules.default
        inputs.home-manager.darwinModules.home-manager
        inputs.nix-homebrew.darwinModules.nix-homebrew
        {
          networking.hostName = hostName;
          module = {
            variables.userName = person.username;
            home.extraModules = [
              person.home
              (person.darwin or { })
            ];
          };
        }
      ];

      specialArgs = {
        inherit inputs;
        lib = eanaLib;
      };
    };
in
{
  flake.darwinConfigurations.macbox = mkDarwin {
    hostName = "macbox";
    person = import ../../home/users/jonas.nix;
  };

  flake.darwinConfigurations.catbox = mkDarwin {
    hostName = "catbox";
    person = import ../../home/users/monika.nix;
  };
}
