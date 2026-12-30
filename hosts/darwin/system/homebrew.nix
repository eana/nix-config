{
  config,
  inputs,
  lib,
  ...
}:
let
  inherit (inputs) homebrew-core;
  inherit (inputs) homebrew-cask;
  inherit (inputs) nikitabobko-tap;

  inherit (config.home-manager.users.${config.module.variables.userName}) module;

  # Casks installed only when the matching Home Manager feature is enabled.
  featureCasks = {
    aerospace = module.aerospace.enable;
    karabiner-elements = module.karabiner.enable;
  };
in
{
  config = {
    homebrew = {
      enable = true;
      casks = [
        # keep-sorted start
        "firefox"
        "google-chrome"
        "markedit"
        "protonvpn"
        "vlc"
        "xnviewmp"
        # keep-sorted end
      ]
      ++ lib.attrNames (lib.filterAttrs (_: enabled: enabled) featureCasks);
      masApps = {
        Bitwarden = 1352778147;
      };
      # HACK: zap needs Full Disk Access in the deleting process, but nix-darwin
      # runs `sudo --user=<owner> ... brew bundle` from the root activation script,
      # and nix-installed apps (ad-hoc signed, rebuilt on every switch) cannot hold
      # a durable FDA grant. Chromium/Firefox zap stanzas glob FDA-gated paths,
      # raise EPERM, and abort the uninstall mid-way, leaving Caskroom receipts
      # behind plus a misleading "enable Full Disk Access" hint (brew's probe path
      # ~/Library/Application Support/com.apple.TCC does not exist on macOS 27).
      # "uninstall" removes the app bundle and receipt but keeps user data.
      # TODO: restore "zap" if nix-darwin ever runs brew outside the root chain.
      onActivation.cleanup = "uninstall";
      # Upgrade casks on activation; without this brew bundle runs --no-upgrade.
      # google-chrome, protonvpn and vlc set auto_updates, so they need greedy.
      onActivation.upgrade = true;
      greedyCasks = true;
      taps = [
        "homebrew/homebrew-core"
        "homebrew/homebrew-cask"
        {
          name = "nikitabobko/homebrew-tap";
          trusted = true;
        }
      ];
    };

    nix-homebrew = {
      enable = true;
      user = config.module.variables.userName;

      taps = {
        "homebrew/homebrew-core" = homebrew-core;
        "homebrew/homebrew-cask" = homebrew-cask;
        "nikitabobko/homebrew-tap" = nikitabobko-tap;
      };
      mutableTaps = false;
      trust.taps = [ "nikitabobko/tap" ];
    };
  };
}
