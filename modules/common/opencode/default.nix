{
  config,
  lib,
  pkgs,
  inputs,
  ...
}:
let
  inherit (lib)
    mkIf
    ;
  cfg = config.module.opencode;
  custom = config.custom or { };
  tuiTheme = if (custom.theme or "gruvbox") == "gruvbox" then "gruvbox" else "catppuccin";
  jsonFormat = pkgs.formats.json { };

  catalog = import ./skills-catalog.nix;

  pluginConfig = import ./plugins.nix {
    inherit lib pkgs;
    contextMode = cfg.contextMode.package;
    enableContextMode = cfg.contextMode.enable;
    enableSnip = cfg.snip.enable;
    enablePonytail = cfg.ponytail.enable;
  };

  skillsConfig = import ./skills.nix {
    inherit lib pkgs;
    enabledSkills = cfg.skills.enabled;
    inherit (cfg.ticket) ticketsRepo;
  };

  # Enumerated by name: home-manager's skills option wants an attrset, not
  # context-mode's own skills dir. New upstream skills need adding here.
  contextModeSkills = lib.optionalAttrs cfg.contextMode.enable (
    builtins.listToAttrs (
      map
        (name: {
          inherit name;
          value = "${cfg.contextMode.package}/share/skills/context-mode/${name}";
        })
        [
          "ctx-doctor"
          "ctx-stats"
          "ctx-upgrade"
        ]
    )
  );

  # OpenCode V2 reads terminal settings from one global cli.json; HM's
  # programs.opencode.tui writes the now-ignored tui.json instead. But
  # OpenCode treats cli.json as live state (it rewrites it via rename on
  # theme/keybind/settings changes), which replaces a managed symlink with a
  # plain file. So this is seeded once, below, instead of kept as a symlink.
  cliJson = jsonFormat.generate "opencode-cli.json" {
    "$schema" = "https://opencode.ai/v2/cli.json";
    # Show pasted text instead of a "[Pasted ~N lines]" placeholder.
    prompt.paste = "full";
    theme.name = tuiTheme;
    keybinds = {
      "session.export" = "none";
      "session.first" = "ctrl+home";
      "session.last" = "ctrl+end";
      "terminal.suspend" = "none";
    };
    diffs.wrap = "word";
    session = {
      sidebar = "auto";
      scrollbar = false;
      thinking = "hide";
    };
    animations = true;
  };

  baseContext = builtins.readFile ./base-context.md;

  ticketAgent = model: description: ''
    ---
    description: ${description}
    mode: subagent
    model: ${model}
    ---

    Follow the instructions in the prompt exactly. Load the skills it names before acting.
  '';
  inherit (pkgs) callPackage;
  garmin-mcp = callPackage ./packages/garmin-mcp {
    inherit (inputs) uv2nix pyproject-nix pyproject-build-systems;
  };

  # Bundles the repo-wiki SKILL.md plus its index/query tools. Installed as a
  # normal package (commands on PATH) and pointed at as the skill directory,
  # so the tools work on any repo, not just inside this flake's devshell.
  repo-wiki = callPackage ./packages/repo-wiki { };
  repoWikiEnabled = lib.elem "repo-wiki" cfg.skills.enabled;

  ticketAgentsEnabled = lib.any (name: lib.elem name cfg.skills.enabled) [
    "ticket-plan"
    "ticket-run"
    "ticket-task"
  ];
in
{
  imports = [ ./interface.nix ];

  config = mkIf cfg.enable {
    # Opt-out baseline: local, mattpocock and superpowers skills are on unless a host
    # explicitly removes them (via mkForce). Linkedin and social skills stay
    # opt-in (see playwright.enable and skills.enabled = [ "social" ... ]).
    module.opencode.skills.enabled = catalog.local ++ [
      "mattpocock"
      "superpowers"
    ];

    home.packages =
      lib.optionals cfg.contextMode.enable [
        cfg.contextMode.runtime
      ]
      ++ lib.optionals cfg.snip.enable [ pkgs.snip ]
      ++ lib.optionals cfg.garmin.enable [ garmin-mcp ]
      ++ lib.optional repoWikiEnabled repo-wiki;

    # Seed cli.json once instead of linking it: OpenCode rewrites the file
    # via rename() on theme/keybind/settings changes, which would unlink a
    # home-manager-managed symlink on first run anyway.
    home.activation.opencodeCliJsonSeed = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      target="$HOME/.config/opencode/cli.json"
      if [ ! -e "$target" ]; then
        install -Dm600 ${cliJson} "$target"
      fi
    '';

    xdg.configFile = {
      "snip/config.toml" = mkIf cfg.snip.enable {
        source = ../../../assets/.config/snip/config.toml;
      };

      "opencode/agents/ticket-planner.md" = mkIf ticketAgentsEnabled {
        text = ticketAgent cfg.ticket.models.planner "Plans, splits, checks and reviews work for the ticket-plan and ticket-run skills.";
      };
      "opencode/agents/ticket-builder.md" = mkIf ticketAgentsEnabled {
        text = ticketAgent cfg.ticket.models.builder "Implements one ticket task (high complexity, retries, review fixes) via the ticket-task skill.";
      };
      "opencode/agents/ticket-builder-light.md" = mkIf ticketAgentsEnabled {
        text = ticketAgent cfg.ticket.models.builderLight "Implements one low-complexity ticket task via the ticket-task skill.";
      };
    };

    programs.mcp = {
      enable = true;
      servers = import ./mcp.nix {
        inherit lib pkgs garmin-mcp;
        enablePlaywright = cfg.playwright.enable;
        enableGarmin = cfg.garmin.enable;
        enableContext7 = cfg.context7.enable;
      };
    };

    programs.opencode = {
      enable = true;
      inherit (cfg) package;

      enableMcpIntegration = true;

      settings = {
        autoshare = false;
        autoupdate = false;
        share = "disabled";
        lsp = import ./lsp.nix { inherit lib pkgs; };
      }
      // import ./permissions.nix { enableSnip = cfg.snip.enable; }
      // {
        inherit (pluginConfig) plugin;
      };

      # Terminal settings live in cli.json (see home.activation above), not here.
      # OpenCode V2 ignores tui.json entirely.

      context = baseContext + cfg.extraContext;

      skills =
        skillsConfig
        // lib.optionalAttrs repoWikiEnabled { repo-wiki = "${repo-wiki}"; }
        // lib.optionalAttrs cfg.playwright.enable {
          linkedin-profile-editor = ../../../assets/.config/opencode/skills/linkedin-profile-editor;
        }
        // contextModeSkills
        // cfg.extraSkills;
    };
  };
}
