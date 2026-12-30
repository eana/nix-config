{ lib, ... }:
{
  options.module.karabiner.enable = lib.mkEnableOption "Karabiner-Elements configuration";
}
