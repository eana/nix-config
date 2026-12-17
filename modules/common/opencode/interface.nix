{
  lib,
  pkgs,
  ...
}:
let
  inherit (lib)
    literalExpression
    mkEnableOption
    mkOption
    types
    ;

  catalog = import ./skills-catalog.nix;
  catalogKeys =
    catalog.local
    ++ (map baseNameOf catalog.mattpocock)
    ++ (map (name: "superpowers-${name}") catalog.superpowers);
  groupAliases = [
    "mattpocock"
    "superpowers"
  ];
in
{
  options.module.opencode = {
    enable = mkEnableOption "opencode";

    package = mkOption {
      type = types.package;
      default = pkgs.opencode;
      defaultText = literalExpression "pkgs.opencode";
      description = "The opencode package to use.";
    };

    extraSkills = mkOption {
      type = types.attrsOf types.path;
      default = { };
      description = "Skills merged on top of the default set.";
    };

    contextMode = {
      enable = mkEnableOption "context-mode plugin and ctx_* tools" // {
        default = true;
      };

      package = mkOption {
        type = types.package;
        default = pkgs.callPackage ./packages/context-mode { };
        defaultText = literalExpression "callPackage ./packages/context-mode { }";
        description = ''
          The context-mode plugin package opencode loads. Built locally from
          the npm tarball, not pkgs.context-mode (pinned to 1.0.143 - no
          plugin entry, no ctx_* tools).
        '';
      };

      runtime = mkOption {
        type = types.package;
        default = pkgs.bun;
        defaultText = literalExpression "pkgs.bun";
        description = ''
          JS runtime for context-mode's ctx_execute, put on PATH. It only
          accepts a host fallback when process.execPath is named node, bun or
          deno; opencode's binary is named opencode, so without this on PATH
          ctx_execute throws "No JavaScript runtime available".
        '';
      };
    };

    snip = {
      enable = mkEnableOption "snip shell-command recording plugin for opencode";
    };

    ponytail = {
      enable = mkEnableOption "ponytail lazy-senior-dev plugin for opencode";
    };

    context7 = {
      enable = mkEnableOption "context7 live documentation MCP server";
    };

    playwright = {
      enable = mkEnableOption "Playwright browser-automation MCP server (for LinkedIn profile editing and similar tasks)";
    };

    garmin = {
      enable = mkEnableOption "Garmin Connect MCP server and auth CLI";
    };

    skills = {
      enabled = mkOption {
        type = types.listOf (types.enum (catalogKeys ++ groupAliases));
        default = catalog.local ++ [
          "mattpocock"
          "superpowers"
        ];
        description = ''
          Skills to enable, by flat skill name (e.g. "nix-check",
          "superpowers-brainstorming", "handoff") or group alias
          ("mattpocock", "superpowers") which expands to every skill in that
          group. Unknown names error at eval time.
        '';
      };
    };

    ticket.ticketsRepo = mkOption {
      type = types.str;
      default = "eana/agent-tickets";
      description = ''
        Default tickets repo for the ticket-plan, ticket-run and ticket-task
        skills. An `org/repo` value is resolved by the ghq-lookup skill and
        cloned when missing; an absolute path is used as-is. A
        `Tickets repo: <value>` line in a project's AGENTS.md overrides it
        per project.
      '';
    };

    ticket.models = {
      planner = mkOption {
        type = types.str;
        default = "github-copilot/claude-sonnet-5";
        description = "Model for the ticket-planner subagent (split, check, review, grade).";
      };
      builder = mkOption {
        type = types.str;
        default = "github-copilot/claude-sonnet-5";
        description = "Model for the ticket-builder subagent (high-complexity tasks, retries, review fixes).";
      };
      builderLight = mkOption {
        type = types.str;
        default = "github-copilot/claude-haiku-4.5";
        description = "Model for the ticket-builder-light subagent (low-complexity tasks).";
      };
    };

    extraContext = mkOption {
      type = types.lines;
      default = "";
      description = "Context appended after the base context.";
    };
  };
}
