---
generated_commit: ca24f930e69939ede2d68ba4f36d0ae546ca9036
generated_at: 2026-12-30T14:41:00Z
source_paths:
  - modules/common
---

# modules/common

Home Manager modules imported on all three hosts through `modulesFromDir`, and exported as
`flake.homeModules.<camelCaseName>` from `flake.nix`. The collected modules are atuin,
custom, git, gpg-agent, kitty, mpv, nixvim, opencode, podman, ssh-client, tmux and zsh (12
directories with a `default.nix`). `modulesFromDir` camel-cases the directory name, so the
exports are `gpgAgent` and `sshClient` while the options stay `module.gpg-agent` and
`module.ssh-client`.

Host wiring: all three hosts go through `hosts/shared/home-manager/base.nix`, which returns
`inputs.nixvim.homeModules.nixvim` plus `builtins.attrValues (modulesFromDir modulesDir)`.
`hosts/linux/home-manager/default.nix` and `hosts/synology/home-manager/default.nix` call it
with `modulesDir = ../../../modules/common`; `hosts/darwin/default.nix` calls it from
`module.home.extraModules` next to `modulesFromDir ../../modules/darwin`. Linux adds
`modules/linux` (minus `libvirt`); synology imports only `modules/common`.
The binary-cache system module no longer lives here: it moved to
`modules/shared/nix-cache.nix`, which reads its substituters and keys from top-level
`nix/cache.nix`. It is imported from
`hosts/shared/nix/default.nix` (linux, darwin) and `hosts/synology/nix/default.nix`.

## Module pattern

- `<name>/interface.nix` declares `options.module.<name>`.
- `<name>/default.nix` binds `cfg = config.module.<name>`, imports `./interface.nix`, and
  wraps its config in `mkIf cfg.enable`.
- `modulesFromDir` only collects `<name>/default.nix` one level deep. Files in nested
  directories (`nixvim/plugins/*.nix`, `opencode/packages/*/default.nix`) are imported by
  hand.
- `custom/` is the exception: it declares `options.custom.*` directly.

## Modules

### Shell and terminal

- `zsh/` - `programs.zsh` with oh-my-zsh, 10000-line shared history, autosuggestion, syntax
  highlighting, an AWS `ax` helper, a paste-slowness fix and fzf's built-in history
  widget via `programs.fzf` with zsh integration (ctrl+r, multiline-safe; replaces the
  `zsh-fzf-history-search` plugin; fzf default options include `--tmux 80%,80%`). `p10kConfigFile` defaults to `assets/.p10k.zsh`; when non-null it is installed as
  `~/.p10k.zsh` and sourced from init content. Keybindings include ctrl+arrows, Home/End
  variants, `\e^?` (backward-kill-word) and `\ed` (kill-word, i.e. alt+d deletes forward).
- `tmux/` - `programs.tmux` plus a platform clipboard (`pbcopy` on Darwin,
  `${pkgs.wl-clipboard}/bin/wl-paste` on Linux, `wl-clipboard` installed on Linux), prefix
  key from `shortcut` (default `a`), resurrect plugin, `allow-passthrough on` (lets apps
  such as opencode send DCS-wrapped OSC 52 to the outer terminal) and a large hand-written
  keybinding block.
- `kitty/` - `programs.kitty`; default colors come from `colors/tokyo-night.nix`, font
  defaults from `config.custom.fonts` via `lib.mkDefault`, plus opacity and keybindings.

### Git, SSH, GPG, history

- `git/` - `identity` (`nullOr str`, default null = no global user or signing) plus an
  `identities` submodule (`name`, `email`, `key`, `sshKey` all `nullOr str` default null;
  `pathPatterns` list). The module holds no personal data: `home/users/jonas.nix` defines the
  `personal` identity and selects it. Assertions require the selected identity to exist with
  non-empty name and email, and every set field to be non-empty. Each identity with any field
  set renders `.gitconfig-<id>` (`[user]` name/email/signingkey, `[core] sshCommand = ssh -i <sshKey> -o IdentitiesOnly=yes`), included per `gitdir:` pattern. Signing (`openpgp`,
  `signByDefault`) is enabled only when the chosen identity has a `key`. Adds `sops` and
  `meld`, aliases, rerere, `sopsdiffer`, meld difftool; `ghq`, `glab` and `gh` each have their
  own enable option (all default true).
- `gpg-agent/` - `defaultGpgSettings` (all `mkDefault`: cache TTL 86400, `pinentry-tty`)
  merged with `cfg.settings`, plus `home.packages = [ cfg.package ]` (gnupg).
- `ssh-client/` - builds `programs.ssh.settings` from `hosts`/`globalOptions` and a
  provisioning script that copies the decrypted `secretsFile` to `~/.ssh/config.d/ssh-hosts`
  (removes it when missing). Linux uses a `systemd.user.paths` unit keyed on `PathChanged`
  plus a oneshot service; Darwin uses a launchd agent with `RunAtLoad` and `WatchPaths`.
  `enableDefaultConfig` defaults to false.
- `atuin/` - `programs.atuin` (flags `--disable-up-arrow`, `--disable-ctrl-r`), settings
  merged with sync settings, plus a login script run by `systemd.user.services.atuin-login`
  on Linux and `launchd.agents.atuin-login` on Darwin when sync is enabled with a
  credentials file.

### Containers

- `podman/` - `services.podman`; `machine.enable` defaults to `isDarwin` (4096 MB, 2 cpus,
  50 GB disk, `/Users`, `/private`, `/var/folders` mounts); `podman-compose`; `docker` /
  `docker-compose` aliases. On every Linux host it enables the `systemd.user.sockets.podman`
  socket; only the `DOCKER_HOST` session variable depends on `dockerCompat` (default true,
  Linux only).

### Media

- `mpv/` - the interface builds a wrapper that puts a `python3.withPackages` (python-dateutil,
  ifaddr, lxml, requests, upnpclient) on `PATH`/`PYTHONPATH` and execs mpv. The default
  installs it, writes `mpv/input.conf` and `mpv/mpv.conf` (defaults from
  `assets/.config/mpv/mpv-darwin.conf` on darwin, `assets/.config/mpv/mpv.conf` elsewhere),
  installs the mpvDLNA script (`chachmu/mpvDLNA` v3.4.1) and generates
  `script-settings/mpvDLNA.conf` (`dlnaTimeout` default 5, optional server names/addresses).
  Enabled on linux (`home/profiles/linux.nix`) and darwin (`home/profiles/darwin.nix`).

### custom and colors

- `custom/default.nix` imports `fonts.nix` (`custom.fonts.monospace` default `MesloLGS NF`,
  `custom.fonts.monoSize` default 11) and `theme.nix` (`custom.theme`, enum
  `gruvbox | tokyo-night`, default `gruvbox`).
- Readers of `config.custom`: kitty (`fonts`), `nixvim/colorscheme.nix` (`theme`),
  `opencode/default.nix` (`theme` for `cli.json`), and in `modules/linux` waybar (`theme`)
  and foot (`fonts`). `home/profiles/workstation.nix` sets `custom.theme = "gruvbox"`.
- `colors/tokyo-night.nix` - plain color data (`hex`, `withHash`), not a module.

### nixvim

- `nixvim/default.nix` imports `autocmds.nix`, `colorscheme.nix`, `interface.nix`,
  `keymaps.nix` and `./plugins`; under `cfg.enable` it configures `programs.nixvim` (options,
  globals, highlights, clipboard, LSP/lint/format packages).
- `nixvim/interface.nix` - `enable`, `wrapColumn` (80), `softWrapEnabled` (false),
  `copilotAuthProviderUrl` (null; `strMatching "https://[^/]+/"`, stored in the Nix store,
  takes precedence) and `copilotAuthProviderUrlFile` (null; path to the decrypted GHE.com URL,
  set to `config.age.secrets.ghe.path` in `hosts/shared/home-manager/user.nix`). When both
  are null copilot.lua uses public GitHub.
- `plugins/default.nix` imports 15 plugin files (blink-cmp, bufferline, conform-nvim,
  copilot, d2, gitsigns, lint, lsp, lualine, mini, render-markdown, snacks-nvim,
  themery-nvim, treesitter, which-key) and enables indent-blankline, trim, web-devicons,
  nvim-autopairs, grug-far, persistence, diffview, trouble and lz-n inline, with undotree as
  an extra plugin.
- `conform-nvim.nix` no longer configures topiary/nushell formatting (`topiary-nushell.nix`
  and the `topiary` extra package were removed); `d2.nix` and `treesitter.nix` use
  `plugins/d2-grammar-src.nix` (tree-sitter-d2 pinned at revision `6268cff`; d2-vim at `a780dac`).
- `copilot.nix` - copilot-lua with telemetry off and suggestions/panel disabled,
  a `CopilotToggle` command and a `CopilotGitMessage` command (`<leader>cg`) that sends
  `git diff --cached` to copilot-language-server's internal `conversation/create` request
  (`chatMode = "Ask"`, model `claude-haiku-5.5`), collects the streamed `$/progress` reply and
  inserts it at the top of the commit buffer. Its prompt enforces lowercase imperative
  subjects up to 60 chars, the allowed scopes (or those in `.conform.yml`) and ASCII-only
  output. copilot-chat was removed, along with its `<leader>cc/cs/cr/ce/cD/cp` keymaps and
  `copilot_chat` autocmds. `auth_provider_url` comes from `copilotAuthProviderUrl` directly,
  or, when only the file option is set, from `_M.gheUrl`, read and validated at startup in
  `extraConfigLuaPre` (warns if missing or invalid).
- `keymaps.nix` - alt+d deletes the word forward (`"_dw` in normal mode, `<C-o>de` in
  insert); `<M-BS>` deletes the word back, matching kitty's opt+backspace (`ESC DEL`).
- TODO in `treesitter.nix`: hmts.nvim nil-node crash (upstream issue #24).

### opencode

The `codebaseMemory.*` options and the whole codebase-memory-mcp integration were removed
in commit `603970d` (`chore(module): remove codebase-memory-mcp`): the MCP server entry,
the generated skill/agents/plugin, `codebase-memory-context.md` and the
`packages/codebase-memory-mcp` / `packages/codebase-memory-opencode` package directories
are all gone.

Options (`interface.nix`): `enable`, `package` (default `pkgs.opencode`), `extraSkills`
(`attrsOf path`), `contextMode.enable` (default **true**), `contextMode.package` (default
a locally built `./packages/context-mode`, not `pkgs.context-mode`) / `contextMode.runtime`
(default `pkgs.bun`), `context7.enable`, `snip.enable`, `ponytail.enable`, `playwright.enable`, `garmin.enable`,
`skills.enabled` (list of catalog names and the `mattpocock` / `superpowers` group names),
`ticket.ticketsRepo` (default `eana/agent-tickets`),
`ticket.models.planner` / `ticket.models.builder` (default
`github-copilot/claude-sonnet-5`) and `ticket.models.builderLight` (default
`github-copilot/claude-haiku-4.5`), and `extraContext`.

The `copilotAutoModel.*` options and the `opencode-github-copilot-auto-model` package were
removed. `contextMode.enable` is true by default: context-mode (2.2.25) is loaded as a plugin, not an MCP server, and its old AGENTS.md routing block is no longer appended to `context`.

`default.nix` imports only `./interface.nix`. `plugins.nix`, `skills.nix`, `mcp.nix`,
`lsp.nix` and `permissions.nix` are called as functions with `import ./x.nix { ... }`.
Under `cfg.enable` it sets:

- `module.opencode.skills.enabled` to the opt-out baseline (see Skills).
- `home.packages`: `cfg.contextMode.runtime` when `contextMode.enable`, `pkgs.snip` when
  snip is enabled, the `garmin-mcp` package when garmin is enabled, and the `repo-wiki`
  package when `repo-wiki` is in `skills.enabled`.
- `xdg.configFile."snip/config.toml"` from `assets/` when snip is enabled.
- `home.activation.opencodeCliJsonSeed`: installs `~/.config/opencode/cli.json` (mode 600)
  only if it does not exist yet, because OpenCode rewrites the file via rename on
  theme/keybind/settings changes and would replace a managed symlink. It is a generated JSON
  v2 config with `prompt.paste = "full"`, `theme.name` = `gruvbox` when `custom.theme` is gruvbox, `catppuccin` otherwise,
  keybinds `session.export` / `terminal.suspend` = `none`, `session.first` = `ctrl+home`,
  `session.last` = `ctrl+end`, `diffs.wrap = "word"`, `session` sidebar/scrollbar/thinking
  settings and `animations = true`. Terminal settings are not written through
  `programs.opencode.tui`: OpenCode V2 ignores `tui.json`.
- `programs.mcp.enable = true` with servers from `mcp.nix`.
- `programs.opencode`: `enable`, `package`, `enableMcpIntegration = true`,
  `settings` (`autoshare = false`, `autoupdate = false`, `share = "disabled"`, the LSP
  servers, the permission rules, and `plugin` = the plugins from `plugins.nix`), and
  `context` = `base-context.md` + `extraContext`. Home Manager writes this to
  `~/.config/opencode/AGENTS.md`, so `base-context.md` becomes the user-level agent
  instruction file on every host.
- `programs.opencode.skills`: the catalog result plus `repo-wiki` (replaced by the package
  output) when enabled, `linkedin-profile-editor` when playwright is enabled, the three
  context-mode skills when `contextMode.enable`, and `extraSkills`.
- Three ticket agents as `xdg.configFile."opencode/agents/ticket-*.md"` (planner, builder,
  builder-light) rendered from `cfg.ticket.models`, installed only when at least one of
  `ticket-plan`, `ticket-run`, `ticket-task` is enabled.

#### Plugins

`plugins.nix` takes `contextMode`, `enableContextMode`, `enableSnip` and `enablePonytail` and
returns the plugin entries for `programs.opencode.settings.plugin`: the context-mode package
directory `${contextMode}/lib/context-mode` (OpenCode V2 only accepts directories; its
`package.json` exports resolve `./server` to `opencode/plugin.js`), `opencode-snip` and
`ponytail`, each only when its flag is set. context-mode is never also an MCP server (it then
serves an empty tool list, upstream #623). context-mode is on by default; snip and ponytail
are off (ponytail is enabled in `home/profiles/workstation.nix`).

#### Skills

- `skills.enabled` is set both as the option default and in `config`:
  `module.opencode.skills.enabled = catalog.local ++ [ "mattpocock" "superpowers" ]`. Because
  list definitions merge, a host setting (`home/profiles/workstation.nix` sets
  `skills.enabled = [ ]`) adds to the baseline instead of replacing it. Removing local,
  mattpocock or superpowers skills requires `lib.mkForce`. The code comment says this opt-out baseline is
  intended.
- `skills-catalog.nix` - `local` (13: flake-parts, ghq-lookup, git-commit, gitlab-cli-tool,
  nix-check, nix-coding, nix-config, repo-wiki, retro, style, ticket-plan, ticket-run,
  ticket-task), `anthropic` (1: skill-creator), `mattpocock` (2, as `<category>/<name>`:
  `engineering/research`, `productivity/handoff`) and `superpowers` (14). The `social` group
  was removed.
- `skills.nix` maps `local` names to `assets/.config/opencode/skills/<name>` (except
  `ticket-task`, rendered by `runCommand` with `ticketsRepo` substituted into `SKILL.md` and
  `references/workflow.md`), fetches `obra/superpowers` v7.1.0 (installed with a
  `superpowers-` prefix), `mattpocock/skills` at revision `558baad` (installed under the last
  path part, e.g. `research`, `handoff`) and `anthropics/skills` at revision `719bc4d`
  (installed as `skill-creator`), and expands group names. Unknown names in the
  option enum fail evaluation.
- The option enum is `catalog.local ++ (map baseNameOf catalog.mattpocock) ++ ["superpowers-<name>"]` plus the aliases `mattpocock` and `superpowers`. `skills.nix` also builds an `anthropic` group and
  `skill-creator`, but neither is in that enum, so they are currently not selectable.

#### MCP servers

`mcp.nix` - three entries: `playwright` (with `playwright.enable` and if
`pkgs.playwright-mcp` exists, `enabled = false`),
`context7` (if `pkgs.context7-mcp` exists; `enabled` follows `context7.enable`) and `garmin`
(with `garmin.enable`, `enabled = false`). The `k8s`, `opentofu` and `sequential-thinking`
entries were removed. There is no `context-mode` or `codebase-memory` entry.

#### LSP, permissions

- `lsp.nix` - `nixd` (the command is actually `pkgs.nil`), `jsonls`, `yamlls`, `gopls`,
  `bashls`, `biome`.
- `permissions.nix` - deny: `age *`, `sops *`, agenix/ragenix, `sudo`, `doas`, `git push`,
  `nix profile`, `nix-env`, `prek run --all-files`, `pre-commit run --all-files` (agents
  should run hooks only on changed files), `systemctl`, `launchctl`, `terraform`/`tofu`/`tf destroy`,
  filesystem-wide scans (`find`/`fd`/`rg`/`grep -r`/`du` on `/` or `/nix/store`) and
  destructive root/home ops (`rm -rf /`, `rm -rf ~*`, `chmod -R`/`chown -R` on `/`,
  `dd of=/dev/*`, `mkfs`);
  ask: `darwin-rebuild`, `nixos-rebuild`, `nh`, `home-manager`, `git commit`, `locate`,
  ssh/scp/sftp/remote rsync, terraform/tofu/tf, docker, podman, kubectl, brew,
  `pip install`, `npm install -g`, and substring matches of age/sops; allow: ssh-keygen,
  ssh-add, ssh-agent. With snip enabled every rule is duplicated with a `snip ` prefix.

#### Packages (`opencode/packages/`)

One directory per package, each with a `default.nix`: `context-mode` (2.2.25),
`garmin-mcp` (`Taxuspt/garmin_mcp` at `f1df050`, built with `uv2nix` / `pyproject-nix` /
`pyproject-build-systems`), `opencode-snip` (3.0.3), `ponytail` (5.3.2) and `repo-wiki` (plus `repo-wiki-index.py` and `repo-wiki-query.py`). The
`codebase-memory-mcp` and `codebase-memory-opencode` packages were removed in commit
`603970d`; `opencode-github-copilot-auto-model` was removed later.

- `repo-wiki/default.nix` - a `runCommand` that copies
  `assets/.config/opencode/skills/repo-wiki/SKILL.md` to `$out/SKILL.md`, installs the two
  Python scripts under `$out/share/repo-wiki/` and wraps them as `bin/repo-wiki-index` and
  `bin/repo-wiki-query` with a Python environment (numpy, requests, tree-sitter,
  tree-sitter-language-pack). The tools embed through Ollama (`OLLAMA_URL`, default
  `http://localhost:11434`; model `REPO_WIKI_EMBED_MODEL`, default
  `qwen3-embedding:0.6b`) and store the index in `.wiki-cache/`. The same package is in the
  devshell (`dev/flake-module.nix`).

## Non-module files

- `colors/tokyo-night.nix` - color data (see above). `nix-cache.nix` moved to
  `modules/shared/nix-cache.nix` (settings in `nix/cache.nix`); `topiary-nushell.nix` was
  removed.

## HACK comments

- `opencode/packages/context-mode/default.nix` (2.2.25): `dontInstallAgentSkills = 1`
  because the `installAgentSkills` auto-glob picks up duplicate `context-mode` skills under
  other agents' bundles (claude-code/, codex/, pi/) and fails the build; only `skills/*/` is
  installed by hand. (Separate TODO: built locally because nixpkgs is stuck on 1.0.143,
  which lacks `opencode/plugin.js`.) The package is a plain copy (`opencode`, `server.mjs`,
  `cli.mjs`, `hook.mjs`, `hooks`, `skills`, `package.json`) into `lib/context-mode`;
  `default.nix` links its `ctx-doctor`, `ctx-stats` and `ctx-upgrade` skills.
- `opencode/packages/ponytail/default.nix`: `workaroundForOpencodePluginProbe` stubs
  `tui.mjs`/`rpc.mjs`, adds a CommonJS `gui-experimental.cjs` no-op, and re-exports the real
  entry from `server.mjs`; a missing probed entry otherwise aborts the whole plugin reload,
  including built-in provider plugins such as github-copilot.
- `opencode/packages/garmin-mcp/default.nix`: upstream `uv.lock` only has a fitparse sdist, so
  setuptools is declared as a build-system requirement; wheel `sourcePreference` keeps
  pydantic-core and cryptography from building from sdist.

The `codebase-memory-mcp`/`codebase-memory-opencode` HACKs (mimalloc allocator crash,
hardcoded plugin path substitution) no longer apply; both packages were deleted with the
rest of the codebase-memory-mcp integration in commit `603970d`. The former cli.json and
copilotAutoModel HACKs are gone: cli.json is now seeded by an activation script (plain
comment, no HACK) and the auto-model plugin was removed.

## Related pages

- [assets](../assets/index.md)
- [modules/linux](../modules-linux/index.md)
- [home](../home/index.md)
- [dev](../dev/index.md)
