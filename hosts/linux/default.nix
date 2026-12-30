{ config, pkgs, ... }:
{
  imports = [
    # keep-sorted start
    ../shared/default.nix
    ../shared/home-manager/interface.nix
    ../shared/home-manager/user.nix
    ../shared/system/linux.nix
    ./account.nix
    ./disko.nix
    ./hardware-configuration.nix
    ./home-manager/default.nix
    ./nix/default.nix
    ./system/audio.nix
    ./system/boot.nix
    ./system/environment.nix
    ./system/gdm.nix
    ./system/hardware.nix
    ./system/networking.nix
    ./system/nvidia.nix
    ./system/packages.nix
    ./system/security.nix
    ./system/services.nix
    ./system/virtualization.nix
    # keep-sorted end

    ../../modules/linux/libvirt/default.nix
  ];

  age.identityPaths = [ "/etc/age/keys.txt" ];

  users.users.${config.module.variables.userName}.extraGroups = [
    "video"
    "ydotool"
  ];
  users.defaultUserShell = pkgs.zsh;

  hardware.nvidiaPrime.enable = true;

  console.keyMap = "us";
  i18n = {
    defaultLocale = "en_US.UTF-8";
    inputMethod.enabled = null;
  };

  module.libvirt = {
    enable = true;
    user = config.module.variables.userName;
    gui.enable = true;
    platformCpu = "intel";
  };

  system.stateVersion = "24.05";
}
