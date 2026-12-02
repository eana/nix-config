{ lib, ... }:
{
  options.module.nixvim = {
    enable = lib.mkEnableOption "nixvim";
    copilotAuthProviderUrl = lib.mkOption {
      type = lib.types.nullOr (lib.types.strMatching "https://[^/]+/");
      default = null;
      description = ''
        GitHub Enterprise auth provider URL, for example `https://<host>/`. Takes
        precedence over `copilotAuthProviderUrlFile`. Stored in the Nix store.
        When both are null, copilot.lua uses public GitHub.
      '';
    };

    copilotAuthProviderUrlFile = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = ''
        Path to the decrypted file holding the GitHub Enterprise auth provider URL,
        for example `/run/agenix/ghe`. Contents must be a single line like
        `https://<host>/`. GHE.com (data residency) only; self-hosted GHES is not
        supported. When null, copilot.lua uses public GitHub.
      '';
    };

    wrapColumn = lib.mkOption {
      type = lib.types.int;
      default = 80;
      description = "Soft wrap column target.";
    };

    softWrapEnabled = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Whether soft wrapping is enabled by default.";
    };
  };
}
