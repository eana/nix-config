{ inputs, lib, ... }:

{
  imports = [
    # keep-sorted start
    ../shared/default.nix
    ../shared/home-manager/interface.nix
    ../shared/home-manager/user.nix
    ../shared/system/darwin.nix
    ./account.nix
    ./home-manager/default.nix
    ./nix/default.nix
    ./system/defaults.nix
    ./system/dns-switcher.nix
    ./system/environment.nix
    ./system/homebrew.nix
    ./system/packages.nix
    # keep-sorted end
  ];

  module.home.extraModules = [
    ../../home/profiles/workstation.nix
    ../../home/profiles/darwin.nix
    ./home-manager/file-associations.nix
    ./home-manager/nightlight.nix
  ]
  ++ builtins.attrValues (lib.eana.modulesFromDir ../../modules/darwin)
  ++ import ../shared/home-manager/base.nix {
    inherit inputs;
    modulesFromDir = lib.eana.modulesFromDir;
    modulesDir = ../../modules/common;
  };

  age.identityPaths = [ "/etc/age/keys.txt" ];

  services.openssh.enable = true;

  system = {
    configurationRevision = inputs.self.rev or inputs.self.dirtyRev or null;
    stateVersion = 6;
  };
}
