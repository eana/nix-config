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
    rev = "v7.0.2";
    hash = "sha256-rP5YsyGuPd9YSW/Fj3aukrq1bLuV+nwwQMK4JaZQgkI=";
  };

  socialSkillsSrc = pkgs.fetchFromGitHub {
    owner = "inklate";
    repo = "social-skills";
    rev = "v0.1.0";
    hash = "sha256-ba6eKvREZ1a5WPKiXpWUUKD1cpAz7h0OF0hpIyTYXdY=";
  };

  anthropicSkillsSrc = pkgs.fetchFromGitHub {
    owner = "anthropics";
    repo = "skills";
    rev = "c82f95bc9d46711013adb11f692bcd915f559ce0";
    hash = "sha256-nRGOpLtU+chTbXIm5j9nKTLWFhGz4I16NF3f0GAZibU=";
  };

  mattpocockSkillsSrc = pkgs.fetchFromGitHub {
    owner = "mattpocock";
    repo = "skills";
    rev = "793bb190af8077b579b3d0e1b6dcfc5f41c21f6f";
    hash = "sha256-wFk35Q3hKA16iQK9CUnypTZQIXEXo9IOLGTpoUjcns4=";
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

  socialSkills = builtins.listToAttrs (
    map (name: {
      inherit name;
      value = "${socialSkillsSrc}/skills/${name}";
    }) catalog.social
  );

  fullCatalog =
    localSkills // anthropicSkills // mattpocockSkills // superpowersSkills // socialSkills;

  groupMembers = {
    mattpocock = builtins.attrNames mattpocockSkills;
    superpowers = builtins.attrNames superpowersSkills;
    social = builtins.attrNames socialSkills;
    anthropic = builtins.attrNames anthropicSkills;
  };

  expandedNames = lib.unique (
    lib.concatMap (
      name: if lib.hasAttr name groupMembers then groupMembers.${name} else [ name ]
    ) enabledSkills
  );
in
lib.filterAttrs (name: _: builtins.elem name expandedNames) fullCatalog
