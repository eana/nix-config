{ lib, ... }:
{
  options.module.home = {
    extraModules = lib.mkOption {
      type = lib.types.listOf lib.types.deferredModule;
      default = [ ];
      description = "Home Manager modules composed for the host user: profiles, platform modules and person modules.";
    };
  };
}
