{ config, ... }:
let
  owner = config.module.variables.userName;
in
{
  users.users.${owner} = {
    isNormalUser = true;
    home = "/home/${owner}";
    extraGroups = [ "wheel" ];
  };
}
