{
  lib,
  pkgs,
  enabledSkills ? [ ],
  ticketsRepo,
}:
let
  catalog = import ./skills-catalog.nix;

  ticketTaskSrc = ../../../assets/.config/opencode/skills/ticket-task;

  ticketTaskSkill = pkgs.runCommand "opencode-skill-ticket-task" { TICKETS_REPO = ticketsRepo; } ''
    cp -r ${ticketTaskSrc} $out
    chmod -R u+w $out
    substituteInPlace $out/SKILL.md $out/references/workflow.md \
      --replace-fail 'eana/agent-tickets' "$TICKETS_REPO"
  '';

  superpowersSrc = pkgs.fetchFromGitHub {
    owner = "obra";
    repo = "superpowers";
    rev = "v7.1.0";
    hash = "sha256-uAzQlxQtuWLyT1XQqm/NOSzkT5TXpQgWLH+tUWMiXSM=";
  };

  anthropicSkillsSrc = pkgs.fetchFromGitHub {
    owner = "anthropics";
    repo = "skills";
    rev = "719bc4d770751e89b8937629f83a2f87bcdef070";
    hash = "sha256-xpSuQcB2C81rJ4PZmTVooP7ZImtxVAbYtRzOsiNC2/I=";
  };

  mattpocockSkillsSrc = pkgs.fetchFromGitHub {
    owner = "mattpocock";
    repo = "skills";
    rev = "03e803c058c5ce2c73de44cf0ebadb3945e136a4";
    hash = "sha256-LsZZUaiQmLDdHKlzwGiL9qQinNZeoQw1MuMu2o9VVO4=";
  };

  localSkills = builtins.listToAttrs (
    map (name: {
      inherit name;
      value =
        if name == "ticket-task" then ticketTaskSkill else ../../../assets/.config/opencode/skills/${name};
    }) catalog.local
  );

  anthropicSkills = builtins.listToAttrs (
    map (name: {
      name = "skill-creator";
      value = "${anthropicSkillsSrc}/skills/${name}";
    }) catalog.anthropic
  );

  superpowersSkills = builtins.listToAttrs (
    map (name: {
      name = "superpowers-${name}";
      value = "${superpowersSrc}/skills/${name}";
    }) catalog.superpowers
  );

  mattpocockSkills = builtins.listToAttrs (
    map (path: {
      name = baseNameOf path;
      value = "${mattpocockSkillsSrc}/skills/${path}";
    }) catalog.mattpocock
  );

  fullCatalog = localSkills // anthropicSkills // mattpocockSkills // superpowersSkills;

  groupMembers = {
    mattpocock = builtins.attrNames mattpocockSkills;
    superpowers = builtins.attrNames superpowersSkills;
    anthropic = builtins.attrNames anthropicSkills;
  };

  expandedNames = lib.unique (
    lib.concatMap (
      name: if lib.hasAttr name groupMembers then groupMembers.${name} else [ name ]
    ) enabledSkills
  );
in
lib.filterAttrs (name: _: builtins.elem name expandedNames) fullCatalog
