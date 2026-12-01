{ lib, ... }:

let
  actions = {
    checkout = "actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1"; # v7
    install-nix = "cachix/install-nix-action@382a9ed9481c7c1f94f68b72ef105b3417c73877"; # v32
    cachix = "cachix/cachix-action@38b082610b782e7e93e209c35fd730d399dee866"; # v17
    cache = "actions/cache@55cc8345863c7cc4c66a329aec7e433d2d1c52a9"; # v6.1.0
    free-disk-space = "jlumbroso/free-disk-space@ceedf095f4ec1a097402bc6bd80831f2e1a6fde6"; # v2.0.0
  };

  # Composite action inputs cannot read secrets, so the caller passes the token.
  nixSetup =
    {
      skipPush ? false,
      nixCache ? true,
    }:
    {
      block = "nix-setup";
      inputs = {
        authToken = "\${{ secrets.CACHIX_AUTH_TOKEN }}";
      }
      // lib.optionalAttrs skipPush { inherit skipPush; }
      // lib.optionalAttrs (!nixCache) { nixCache = false; };
    };

  # Every build depends on the flake itself.
  flakePaths = [
    "flake.nix"
    "flake.lock"
  ];

  # One workflow per build target, filtered by native GitHub path triggers.
  buildPipeline =
    {
      workflowName,
      job,
      jobName,
      paths,
      commands,
      runsOn ? "ubuntu-latest",
      setupSteps ? [ ],
    }:
    {
      github-actions = {
        settings.name = workflowName;
        pathTriggers.extraPaths = paths;
      };

      jobs.${job} = {
        github-actions = {
          name = jobName;
          runs-on = runsOn;
        };
        branches.default.triggers = {
          onPush = true;
          onMergeRequest = true;
        };
        steps = setupSteps ++ [ (nixSetup { }) ];
        inherit commands;
      };
    };
in
{
  first-ci-kit = {
    # Tools the hooks job gets on PATH (`profile`) from a prebuilt store
    # path, instead of evaluating the whole flake / entering a devshell.
    profiles.pre-commit.packages = ps: [
      ps.pre-commit
      ps.pre-commit-install
      ps.version-check
    ];
    profileRegistry.file = "dev/profile-registry.json";
    profileCache = {
      url = "https://eana.cachix.org";
      # Builds uncached profiles; the cachix action pushes them.
      warmup = {
        enable = true;
        uploadFlakeInputs = true;
        uploadCommand = "cachix push eana";
        flakeInputsDirs = [
          "."
          "./dev"
        ];
        pipeline = "profiles";
        jobName = "cache-profiles";
        job = {
          github-actions.name = "Cache CI profiles";
          branches.default.triggers = {
            onPush = true;
            onMergeRequest = true;
          };
          steps = [ (nixSetup { }) ];
        };
      };
    };

    pipelineDefaults.github-actions = {
      defaultRunsOn = "ubuntu-latest";
      defaultBranch = "master";
      pathTriggers.enable = true;
      checkoutAction = actions.checkout;
      stepBlocks.mode = "native";
      settings.concurrency = {
        group = "\${{ github.workflow }}-\${{ github.event.pull_request.number || github.ref }}";
        cancel-in-progress = true;
      };
    };

    stepBlocks.nix-setup = {
      description = "Install Nix and configure the cachix cache";
      inputs = {
        authToken.description = "Cachix auth token";
        skipPush = {
          description = "Do not push to the cache";
          default = false;
        };
        nixCache = {
          description = "Cache Nix fetches and evaluations (~/.cache/nix)";
          default = true;
        };
      };
      steps =
        { inputs }:
        [
          {
            github-actions = {
              name = "Install Nix";
              uses = actions.install-nix;
              "with" = {
                install_url = "https://releases.nixos.org/nix/nix-2.33.0/install";
                extra_nix_config = "narinfo-cache-negative-ttl = 0\naccept-flake-config = true";
              };
            };
          }
          {
            github-actions = {
              name = "Nix cache (cachix)";
              uses = actions.cachix;
              "with" = {
                useDaemon = true;
                name = "eana";
                inherit (inputs) authToken skipPush;
              };
            };
          }
          {
            github-actions = {
              name = "Cache Nix fetches and evaluations";
              # Native mode passes inputs as expressions, so gate at runtime.
              "if" = "inputs.nixCache == 'true'";
              uses = actions.cache;
              "with" = {
                path = "~/.cache/nix";
                key = "nix-\${{ runner.os }}-\${{ hashFiles('flake.lock', 'dev/flake.lock') }}";
                restore-keys = "nix-\${{ runner.os }}-";
              };
            };
          }
        ];
    };

    pipelines = {
      # Pull requests only: pre-commit hooks and the version-pin check.
      "pull-request" = {
        github-actions.settings.name = "Pull Request";

        jobs.hooks = {
          steps = [ (nixSetup { nixCache = false; }) ];
          profile = "pre-commit";
          github-actions.name = "Hooks";
          branches.default.triggers = {
            onPush = true;
            onMergeRequest = true;
          };
          commands = [
            "pre-commit-install"
            "prek run --all-files"
            "version-check --check"
          ];
        };
      };

      profiles.github-actions = {
        settings.name = "CI profiles";
        pathTriggers.extraPaths = [
          "dev/profile-registry.json"
          "flake.lock"
          "dev/flake.lock"
        ];
      };

      nixbox = buildPipeline {
        workflowName = "nixbox";
        job = "build-nixbox";
        jobName = "Build nixbox";
        paths = flakePaths ++ [
          "home/users/jonas/common.nix"
          "home/users/jonas/linux.nix"
          "home/users/shared.nix"
          "hosts/nixbox/**"
          "hosts/shared/**"
          "modules/common/**"
          "modules/linux/**"
        ];
        setupSteps = [
          {
            github-actions = {
              name = "Free Disk Space";
              uses = actions.free-disk-space;
            };
          }
        ];
        commands = [
          "nix build --print-build-logs .#nixosConfigurations.nixbox.config.system.build.toplevel"
        ];
      };

      macbox = buildPipeline {
        workflowName = "macbox";
        job = "build-macbox";
        jobName = "Build macbox";
        runsOn = "macos-latest";
        paths = flakePaths ++ [
          "home/users/jonas/common.nix"
          "home/users/jonas/darwin.nix"
          "home/users/shared.nix"
          "hosts/macbox/**"
          "hosts/shared/**"
          "modules/common/**"
          "modules/darwin/**"
        ];
        commands = [
          "nix build --print-build-logs .#darwinConfigurations.macbox.system"
        ];
      };

      nasbox = buildPipeline {
        workflowName = "nasbox";
        job = "build-nasbox";
        jobName = "Build nasbox";
        paths = flakePaths ++ [
          "home/users/root/common.nix"
          "home/users/root/ds920p.nix"
          "home/users/shared.nix"
          "hosts/nasbox/**"
          "modules/common/**"
          "modules/linux/**"
        ];
        commands = [
          "nix build --print-build-logs .#homeConfigurations.nasbox.activationPackage"
        ];
      };

      devshell-linux = buildPipeline {
        workflowName = "devshell (linux)";
        job = "build-devshell-linux";
        jobName = "Build devshell (linux)";
        paths = flakePaths ++ [ "dev/**" ];
        commands = [ "nix build --print-build-logs .#devShells.x86_64-linux.default" ];
      };

      devshell-darwin = buildPipeline {
        workflowName = "devshell (darwin)";
        job = "build-devshell-darwin";
        jobName = "Build devshell (darwin)";
        runsOn = "macos-latest";
        paths = flakePaths ++ [ "dev/**" ];
        commands = [ "nix build --print-build-logs .#devShells.aarch64-darwin.default" ];
      };
    };
  };
}
