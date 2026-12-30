{ inputs, lib, ... }:
{
  module.home.extraModules = [
    ../../../home/profiles/workstation.nix
    ../../../home/profiles/linux.nix
  ]
  ++ import ../../shared/home-manager/base.nix {
    inherit inputs;
    modulesFromDir = lib.eana.modulesFromDir;
    modulesDir = ../../../modules/common;
  }
  ++ builtins.attrValues (
    lib.filterAttrs (name: _: name != "libvirt") (lib.eana.modulesFromDir ../../../modules/linux)
  );

  home-manager.extraSpecialArgs = {
    inherit inputs;
    nixvimInput = inputs.nixvim;
  };
}
