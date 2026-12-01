{ self, inputs, ... }:
{
  imports = [
    inputs.dev-flake.flakeModule
    inputs.first-ci-kit.flakeModules.default
    inputs.first-ci-kit.flakeModules.git-hooks
    ./ci.nix
  ];

  # Dev configuration
  dev.name = "devbox";

  perSystem =
    {
      config,
      pkgs,
      lib,
      system,
      ...
    }:
    let
      version-check = pkgs.writeShellScriptBin "version-check" ''
        exec ${pkgs.python3}/bin/python3 ${./version-check.py} "$@"
      '';
      # Same package the opencode HM module installs on hosts; exposed here
      # so the devshell can index this repo without duplicating the scripts.
      repo-wiki = pkgs.callPackage ../modules/common/opencode/packages/repo-wiki { };
    in
    {
      # Must use _module.args.pkgs (not a let binding) so submodules
      # like dev-flake's devshell resolve pkgs through the module
      # system. No reference to the parameter pkgs - import fresh.
      _module.args.pkgs = import inputs.nixpkgs {
        inherit system;
        config.allowUnfree = true;
      };

      treefmt = import ./treefmt.nix { inherit pkgs; };
      pre-commit = import ./hooks.nix { inherit pkgs lib version-check; };

      # The flake only supports x86_64-linux and aarch64-darwin, so the
      # linux hosts and the darwin host are mutually exclusive per system.
      packages = {
        agenix = pkgs.callPackage "${inputs.agenix}/pkgs/agenix.nix" { };
        pre-commit = config.pre-commit.settings.package;
        pre-commit-install = pkgs.writeShellScriptBin "pre-commit-install" ''
          #!${pkgs.runtimeShell}
          # prek install only installs the git hooks; it never writes the
          # config symlink, so do that first (same as the devshell startup).
          ln -sf ${config.pre-commit.settings.configFile} .pre-commit-config.yaml
          ${pkgs.prek}/bin/prek install -f --hook-type pre-commit --hook-type pre-push --hook-type commit-msg
        '';
        inherit version-check repo-wiki;
      }
      // lib.optionalAttrs (system == "x86_64-linux") {
        nasbox = self.homeConfigurations.nasbox.activationPackage;
        nixbox = self.nixosConfigurations.nixbox.config.system.build.toplevel;
      }
      // lib.optionalAttrs (system == "aarch64-darwin") {
        macbox = self.darwinConfigurations.macbox.system;
      };

      # flake-parts' `formatter.<system>` is a package output group, so
      # `nix run .#formatter` cannot resolve it (nix run only accepts
      # apps/packages output groups). Export it as an app instead.
      apps.formatter = {
        type = "app";
        program = "${config.treefmt.build.wrapper}/bin/treefmt";
      };

      devshells.default = {
        devshell.startup.pre-commit-install.text = pkgs.lib.mkForce (
          pkgs.lib.replaceStrings [ " install -c " ] [ " install -f -c " ]
            config.pre-commit.installationScript
        );
        env = [
          {
            name = "NIX_USER_CONF_FILES";
            value = toString ./nix.conf;
          }
        ];
        packages =
          (with pkgs; [
            cachix
            deadnix
            nixfmt
            nix-prefetch-github
            python3
            statix
          ])
          ++ [
            config.packages.version-check
            config.packages.repo-wiki
          ];
        commands = [
          {
            name = "repl";
            help = "nix repl with full flake context pre-loaded";
            command = "nix repl --file ${toString ./repl.nix}";
          }
          {
            package = pkgs.writeShellScriptBin "pre-commit" ''
              exec ${pkgs.prek}/bin/prek "$@"
            '';
            help = "Drop-in pre-commit alias that runs prek";
          }
        ];
      };
    };
}
