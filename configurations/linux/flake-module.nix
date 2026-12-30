{ eanaLib, inputs, ... }:
let
  mkLinux =
    {
      hostName,
      person,
      modules ? [ ],
    }:
    inputs.nixpkgs.lib.nixosSystem {
      modules = [
        ../../hosts/linux/default.nix
        inputs.disko.nixosModules.disko
        inputs.agenix.nixosModules.default
        inputs.home-manager.nixosModules.home-manager
        inputs.nix-index-database.nixosModules.nix-index
        {
          networking.hostName = hostName;
          module.variables.userName = person.username;
          module.home.extraModules = [
            person.home
            (person.linux or { })
          ];
        }
      ]
      ++ modules;

      specialArgs = {
        inherit inputs;
        lib = eanaLib;
      };
    };
in
{
  flake.nixosConfigurations.nixbox = mkLinux {
    hostName = "nixbox";
    person = import ../../home/users/jonas.nix;
  };
}
