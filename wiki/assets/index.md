---
generated_commit: ca24f930e69939ede2d68ba4f36d0ae546ca9036
generated_at: 2026-12-30T14:41:00Z
source_paths:
  - assets
---

# assets

Static files laid out like `$HOME`. Modules reference them by relative path and install
them with `home.file` or `xdg.configFile`. The directory contains no Nix code.

```
assets/.p10k.zsh                 -> ~/.p10k.zsh
assets/.config/...               -> ~/.config/...
assets/.local/share/backgrounds/ -> ~/.local/share/backgrounds/
```

## Contents and consumers

| Path | Contents | Installed by |
| ---- | -------- | ------------ |
| `.p10k.zsh` | powerlevel10k config from the wizard (lean, nerdfont-v3, one line, transient prompt, custom `my_git_formatter`) | `modules/common/zsh` (`p10kConfigFile` default) |
| `.config/mimeapps.list` | default apps: firefox for http/https/html; added associations list opera first for web, plus gedit, evince, libreoffice, gthumb, code-oss; chromium for `about`/`unknown` | `modules/linux/sway` |
| `.config/mpv/mpv.conf` | `hwdec=auto`, `audio-device=pipewire`, `ao=pulse`, `save-position-on-quit`, `[benchmark]` profile | `modules/common/mpv` (`config.mpvConf`) |
| `.config/mpv/input.conf` | mpvDLNA bindings (`ctrl+b`, `;`, `:`), `b apply-profile benchmark` | `modules/common/mpv` (`config.inputConf`) |
| `.config/mpv/mpv-darwin.conf` | darwin variant: only `hwdec=auto`, `save-position-on-quit` and the `[benchmark]` profile; no audio lines | `modules/common/mpv` (`config.mpvConf` default on darwin) |
| `.config/snip/config.toml` | `[display] quiet_no_filter = true` | `modules/common/opencode` when `snip.enable` |
| `.local/share/backgrounds/*.jpg` | six wallpapers (binary) | `modules/linux/sway` (whole directory) |
| `.config/opencode/skills/<name>/` | thirteen opencode skills (see below) | `modules/common/opencode` |

The sway default background is `hannah-grace-dSqWwzrLJaQ-unsplash.jpg`, set in
`modules/linux/sway/interface.nix` (`defaultBackground`) and again in
`home/profiles/linux.nix`. The other images are not referenced by name.

Commit 4133f0f normalized non-ASCII characters to ASCII. Exceptions: `.p10k.zsh` keeps
its nerdfont/powerline glyphs, and the `.jpg` wallpapers are binaries.

## opencode skills

| Skill | Topic |
| ----- | ----- |
| flake-parts | flake-parts and dev-flake |
| ghq-lookup | reading source via ghq |
| git-commit | conventional commits, non-interactive git, staging, signing; scopes taken from the repo (conform/commitlint/git log) |
| gitlab-cli-tool | glab usage (with `references/commands.md`) |
| linkedin-profile-editor | editing a LinkedIn profile through Playwright |
| nix-check | validation commands for this repo |
| nix-coding | Nix style and module patterns |
| nix-config | this repo's structure and conventions |
| repo-wiki | generating a repository wiki with D2 diagrams |
| retro | session retrospective (user-invoked only, `disable-model-invocation`) |
| style | documentation style |
| ticket-plan | splitting a plan into vertical-slice tasks in the tickets repo; writes `spec.md` from a template, can invoke `research` |
| ticket-run | running remaining tasks of a feature, one subagent per task, then two sequential reviewer subagents |
| ticket-task | implementing one task (with `references/workflow.md` and `references/diagrams/ticket-workflow.d2` + `.svg`) |

- Thirteen skills are the `local` group of `modules/common/opencode/skills-catalog.nix`.
  `skills.nix` maps each local name to `assets/.config/opencode/skills/<name>`, except
  `ticket-task`: that directory is copied by a `runCommand` that substitutes the default
  tickets repo `eana/agent-tickets` with `module.opencode.ticket.ticketsRepo` in
  `SKILL.md` and `references/workflow.md`.
- `local` plus the `superpowers` group is enabled by default in `opencode/default.nix`.
- `linkedin-profile-editor` is not in the catalog; `opencode/default.nix` adds it when
  `playwright.enable` is set.
- `codebase-memory-mcp` and its `cbm-new-project` skill were removed (commit `603970d`,
  `chore(module): remove codebase-memory-mcp`); the `module.opencode.codebaseMemory`
  option, its MCP server entry and the generated skill/agents/plugin are gone along with
  the `assets/.config/opencode/skills/cbm-new-project` directory.
- `repo-wiki/SKILL.md` is also copied into the `repo-wiki` package
  (`modules/common/opencode/packages/repo-wiki`), which adds the `repo-wiki-index` and
  `repo-wiki-query` tools. When `repo-wiki` is enabled, opencode points the skill at the
  package output instead of this directory.
- All thirteen `SKILL.md` files set `compatibility: opencode`.
- The ticket skills also install the `ticket-planner`, `ticket-builder` and
  `ticket-builder-light` agent profiles, using `module.opencode.ticket.models`.
- `ticket-workflow.d2` renders to the sibling `.svg` through the `d2-render` hook; commit
  both files.
- Not in `assets/`: `skill-creator` comes from `anthropics/skills`, `superpowers-*` from
  `obra/superpowers`, `social-*` and `idk` from `inklate/social-skills`, and three context-mode skills
  (ctx-doctor, ctx-stats, ctx-upgrade) from the context-mode package. All are fetched or built in `skills.nix` and
  `default.nix`.
- Adding a local skill means adding `<name>/SKILL.md` here and the name to the catalog's
  `local` list. Adding an external skill means adding it to the matching catalog group.
- No CI path filter covers `assets/**`, so changes here do not trigger host builds.

## Related pages

- [modules/common](../modules-common/index.md)
- [modules/linux](../modules-linux/index.md)
