{ config, ... }:
let
  inherit (config.module) home;
  owner = config.module.variables.userName;
in
{
  home-manager.users.${owner} = {
    _module.args = {
      sshSecretsPath = config.age.secrets.ssh-hosts.path;
      atuinSecretsPath = config.age.secrets.atuin.path;
    };
    module.nixvim.copilotAuthProviderUrlFile = config.age.secrets.ghe.path;
    imports = home.extraModules;
    home.enableNixpkgsReleaseCheck = false;
  };
}
