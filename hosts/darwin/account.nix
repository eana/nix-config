{ config, ... }:
let
  owner = config.module.variables.userName;
in
{
  system.primaryUser = owner;

  users.users.${owner} = {
    name = owner;
    home = "/Users/${owner}";
  };
}
