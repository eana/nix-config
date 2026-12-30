{
  config,
  lib,
  pkgs,
  ...
}:

let
  inherit (lib)
    mkDefault
    mkIf
    mkMerge
    ;
  cfg = config.module.git;

  nonEmpty = value: value != null && value != "";

  renderIdentity =
    attrs:
    let
      userFields =
        lib.optional (attrs.name != null) "  name = ${attrs.name}"
        ++ lib.optional (attrs.email != null) "  email = ${attrs.email}"
        ++ lib.optional (attrs.key != null) "  signingkey = ${attrs.key}";
      userLines = lib.optional (userFields != [ ]) "[user]" ++ userFields;
      coreLines =
        lib.optional (attrs.sshKey != null) "[core]"
        ++ lib.optional (
          attrs.sshKey != null
        ) "  sshCommand = ssh -i ${attrs.sshKey} -o IdentitiesOnly=yes";
    in
    if userLines == [ ] && coreLines == [ ] then
      ""
    else
      lib.concatStringsSep "\n" (userLines ++ coreLines) + "\n";

  fileAttrset = lib.foldl' (
    acc: id:
    let
      ident = cfg.identities.${id};
      fileName = ".gitconfig-${id}";
      txt = renderIdentity ident;
    in
    if txt == "" then
      acc
    else
      acc
      // {
        "${fileName}" = {
          text = txt;
        };
      }
  ) { } (lib.attrNames cfg.identities);

  includeEntries = lib.concatMap (
    id:
    let
      ident = cfg.identities.${id};
      pats = ident.pathPatterns;
    in
    if renderIdentity ident == "" then
      [ ]
    else
      map (pattern: {
        condition = "gitdir:" + pattern;
        path = "~/.gitconfig-${id}";
      }) pats
  ) (lib.attrNames cfg.identities);
in
{
  imports = [ ./interface.nix ];

  config = mkIf cfg.enable (mkMerge [
    {
      assertions = [
        {
          assertion =
            cfg.identity == null
            || (
              lib.hasAttr cfg.identity cfg.identities
              && nonEmpty cfg.identities.${cfg.identity}.name
              && nonEmpty cfg.identities.${cfg.identity}.email
            );
          message = "module.git.identity must name an identity with non-empty name and email.";
        }
        {
          assertion = lib.all (
            id:
            let
              ident = cfg.identities.${id};
            in
            (ident.name == null || nonEmpty ident.name)
            && (ident.email == null || nonEmpty ident.email)
            && (ident.key == null || nonEmpty ident.key)
            && (ident.sshKey == null || nonEmpty ident.sshKey)
          ) (lib.attrNames cfg.identities);
          message = "module.git.identities fields must be non-empty when set; the selected global identity also requires name and email.";
        }
      ];

      home = {
        packages = with pkgs; [
          sops
          meld
        ];

        file = fileAttrset;
      };

      programs.git =
        let
          chosen = if cfg.identity == null then null else cfg.identities.${cfg.identity};
        in
        {
          enable = true;
          package = pkgs.git;

          signing = mkIf (chosen != null && chosen.key != null) {
            signByDefault = mkDefault true;
            key = mkDefault chosen.key;
            format = mkDefault "openpgp";
          };

          includes = includeEntries;

          settings = mkMerge [
            {
              core.pager = mkDefault "less";
              alias = {
                "co" = "checkout";
                "lol" =
                  "log --graph --abbrev-commit --pretty=format:'%Cred%h%Creset -%C(yellow)%d%Creset %s %Cgreen(%cr) %C(bold blue)%an <%ae>%Creset' --date=relative";
                "in" = "!git fetch && git log --pretty=oneline --abbrev-commit --graph ..@{u}";
                "out" = "log --pretty=oneline --abbrev-commit --graph @{u}..";
                "unstage" = "reset HEAD --";
                "last" = "log -1 HEAD";
                "alias" = "!git config --get-regexp 'alias.*' | colrm 1 6 | sed 's/[ ]/ = \"/'";
                "mb" = "merge-base master HEAD";
                "ma" = "merge-base main HEAD";
                "mb-rebase" = "!git rebase -i $(git mb)";
                "mb-log" = "!git log $(git mb)..HEAD";
                "mb-diff" = "!git diff $(git mb)..HEAD";
                "ma-diff" = "!git diff $(git ma)..HEAD";
                "pfl" = "push --force-with-lease";
                "ppr" = "pull --all --prune --rebase";
                "au" = "add --update";
                "locate" = "!f() { git ls-tree -r --name-only HEAD | grep -i --color -E $1 - ; } ; f";
                "pushall" = "!git remote | xargs -L1 git push --all";
                "pull" = "pull --all --prune --rebase";
              };

              fetch.prune = true;
              pull.rebase = true;
              push.default = "current";
              commit.verbose = true;

              rerere = {
                enabled = true;
                autoUpdate = true;
              };

              diff = {
                tool = "meld";
                sopsdiffer = {
                  textconv = "sops -d";
                };
              };

              difftool = {
                prompt = false;
                meld = {
                  cmd = "meld $LOCAL $REMOTE";
                };
              };
            }
            (mkIf (chosen != null) {
              user = {
                name = mkDefault chosen.name;
                email = mkDefault chosen.email;
              };
            })
          ];
        };

      programs.delta = {
        enable = mkDefault false;
        options = { };
      };
    }

    (mkIf cfg.ghq.enable {
      home.packages = [ cfg.ghq.package ];
      programs.git.settings.ghq = cfg.ghq.options;
    })

    (mkIf cfg.glab.enable {
      home.packages = [ cfg.glab.package ];
    })

    (mkIf cfg.gh.enable {
      home.packages = [ cfg.gh.package ];
    })
  ]);
}
