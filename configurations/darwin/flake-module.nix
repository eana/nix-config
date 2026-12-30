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

  mkDarwin =
    {
      hostName,
      person,
    }:
    inputs.nix-darwin.lib.darwinSystem {
      pkgs = import inputs.nixpkgs {
        system = "aarch64-darwin";
        config.allowUnfree = true;
        overlays = [ workaroundForAtuinDarwinCheck ];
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
