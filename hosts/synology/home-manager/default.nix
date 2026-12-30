{ inputs, ... }:
let
  eanaLib = import ../../../lib.nix { lib = inputs.nixpkgs.lib; };
  person = import ../../../home/users/root.nix;
in
{
  imports = [
    ../../../home/profiles/base.nix
    person.home
  ]
  ++ import ../../shared/home-manager/base.nix {
    inherit inputs;
    inherit (eanaLib) modulesFromDir;
    modulesDir = ../../../modules/common;
  };

  home.username = person.username;
  home.homeDirectory = "/root";
}
