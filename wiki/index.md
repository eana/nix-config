---
generated_commit: ca24f930e69939ede2d68ba4f36d0ae546ca9036
generated_at: 2026-12-30T14:41:00Z
source_paths:
  - flake.nix
  - flake.lock
  - lib.nix
  - secrets.nix
  - secrets
  - renovate.json5
  - README.md
  - .github
  - .envrc
  - .gitignore
  - .conform.yaml
  - nix
  - packages
  - modules/shared
---

# nix-config architecture

`nix-config` is a single flake that declaratively builds four hosts: `nixbox` (NixOS,
x86_64-linux, user jonas), `macbox` and `catbox` (nix-darwin, aarch64-darwin, users jonas
and monika) and `nasbox` (a standalone Home Manager configuration for the root user on a
Synology NAS, x86_64-linux). Host trees are per platform (`hosts/linux`, `hosts/darwin`,
`hosts/synology`); the person (username plus Home Manager modules) comes from
`home/users/<person>.nix` and is injected by the configuration. It is built with
[flake-parts](https://github.com/hercules-ci/flake-parts) and the
[terlar/dev-flake](https://github.com/terlar/dev-flake) flake module.

![Architecture](diagrams/architecture.svg)

## Root files

| File | Role |
| ---- | ---- |
| `flake.nix` | Declares inputs (with `nixpkgs` as a `nixos-unstable-small` tarball), `systems = [ "x86_64-linux" "aarch64-darwin" ]`, imports `flake-parts.flakeModules.partitions`, `home-manager.flakeModules.default` and the three `configurations/{darwin,linux,synology}/flake-module.nix`. A `dev` partition (`extraInputsFlake = ./dev`, `module.imports = [ ./dev/flake-module.nix ]`) owns `apps`, `checks`, `devShells`, `formatter` and `packages`, keeping `dev-flake` out of the main lock. Sets `_module.args.eanaLib` (nixpkgs `lib` extended with `eana`), exports `flake.homeModules` (from `modules/common`, plus a `default` that imports all of them) and `flake.lib` (`lib.nix`), and sets `nixConfig.extra-substituters` / `extra-trusted-public-keys` for `cache.nixos.org`, `eana.cachix.org` and `nix-community.cachix.org` as literal strings mirrored by hand from `nix/cache.nix`. |
| `flake.lock` | Locked input revisions for the main flake (`dev-flake` is locked in `dev/flake.lock`) (maintained by Renovate lockfile maintenance). The root `nixpkgs` node records the `nixos-unstable-small` tarball URL and revision. |
| `lib.nix` | `modulesFromDir dir`: lists `dir` recursively and keeps only `<dir>/<name>/default.nix` (not the top-level `default.nix`, not deeper paths). Kebab-case directory names become camelCase attribute names; values are `import <path>`. |
| `secrets.nix` | agenix recipients as post-quantum age keys (`age1pq1...`), grouped per machine: macbox (jonas, monika), nasbox (root), nixbox (jonas). Each of the five secrets (`atuin`, `ghe`, `home-gateway-mac`, `home-ssid`, `ssh-hosts`) is encrypted to all recipients. Header comment documents rekeying with `sudo nix run .#agenix -- -r -i /etc/age/keys.txt`. |
| `secrets/*.age` | The five encrypted secret files. |
| `renovate.json5` | See "Dependency updates" below. |
| `.github/workflows/ci.yml` | See "CI" below. |
| `.github/actions/setup-nix/action.yml` | Composite action used by every CI job: installs Nix via `cachix/install-nix-action` v32 (default installer 2.33.0, `narinfo-cache-negative-ttl = 0` plus optional `extra-nix-config`) and, when `cachix-name` is set, configures Cachix (`cachix/cachix-action` v18) with `useDaemon: true`. |
| `nix/cache.nix` | Canonical binary-cache lists (`substituters`, `trusted-public-keys`; same three caches as `nixConfig`). Imported by `modules/shared/nix-cache.nix`, which `hosts/shared/nix/default.nix` and `hosts/synology/nix/default.nix` import. |
| `modules/shared/nix-cache.nix` | Plain system Nix module (not a Home Manager `module.<name>` module), moved from `modules/common/nix-cache.nix`. Imports `../../nix/cache.nix` and sets `nix.settings.substituters` and `nix.settings.trusted-public-keys` from it. Imported explicitly by `hosts/shared/nix/default.nix` (linux, darwin) and `hosts/synology/nix/default.nix`; `modulesFromDir` does not discover it. |
| `packages/aws-export-profile/default.nix` | `stdenv.mkDerivation` packaging `cytopia/aws-export-profile` (pinned `fetchFromGitHub` rev), installed as `bin/aws-export-profile.sh`. Built via `pkgs.callPackage` in `home/profiles/linux.nix`. Not exported as a flake output. |
| `.envrc` | `use flake`, then `unset IN_NIX_SHELL`. |
| `.gitignore` | `/.worktrees`, `/.direnv`, `/.pre-commit-config.yaml`, `/result*`, `secrets/*` except `!secrets/*.age`, `__pycache__/`, and `.wiki-cache*`. |
| `.conform.yaml` | Commit-message policy for `conform`: conventional commits with a lowercase imperative header of at most 60 characters and no trailing period; allowed types `feat`, `fix`, `build`, `chore`, `ci`, `docs`, `perf`, `refactor`, `style`, `test`; allowed scopes `module`, `deps`, `devshell`, `configurations`, `home`, `hosts`, `secrets`, `assets`, `flake`; description also capped at 60 characters. |
| `README.md` | Host list, bootstrap procedures: disko install for nixbox, nix-darwin setup for macOS, agenix re-keying after a macOS reinstall plus `launchctl kickstart` recoveries, and the Synology Nix install and NAS secrets. |

## Flake inputs

`nixpkgs` is a tarball input pinned to the `nixos-unstable-small` channel
(`tarball+https://channels.nixos.org/nixos-unstable-small/nixexprs.tar.zst`), not a
`github:NixOS/nixpkgs` ref.

- Follow `nixpkgs` (`nixos-unstable-small`): `agenix`, `home-manager`,
  `nix-darwin`, `nix-index-database`, `pyproject-nix`, `uv2nix`,
  `pyproject-build-systems`.
- `dev-flake` is not a root input: it lives in `dev/flake.nix` (`extraInputsFlake` of the
  `dev` partition) with its own `dev/flake.lock`.
- Further follows: `uv2nix` follows `pyproject-nix`;
  `pyproject-build-systems` follows `pyproject-nix` and `uv2nix`.
- `pyproject-nix`, `uv2nix` and `pyproject-build-systems` exist only to build the
  `garmin-mcp` package (`modules/common/opencode/packages/garmin-mcp/default.nix`).
- Own nixpkgs: `disko`, `nixvim`, `nix-homebrew`. `flake-parts` uses
  `nixpkgs-lib` from `github:nix-community/nixpkgs.lib`.
- Non-flake sources (`flake = false`): `homebrew-core`, `homebrew-cask`, `nikitabobko-tap`.

The repo defines no global `nixpkgs.overlays`. Overlays in use:
`pyproject-build-systems.overlays.default` inside `garmin-mcp`, and a darwin-local (`configurations/darwin`)
`workaroundForAtuinDarwinCheck` overlay that disables the atuin check when importing
`inputs.nixpkgs` (HACK, removed once the pinned channel contains upstream fix
`34f4a531e8fb` / PR #574509).

## How a change reaches a host

1. `flake.nix` imports the three configuration modules (and `dev/flake-module.nix` through
   the `dev` partition).
1. `configurations/linux` (`mkLinux`) and `configurations/darwin` (`mkDarwin`) build one
   system per `{ hostName, person }` pair: `nixosConfigurations.nixbox` (jonas),
   `darwinConfigurations.macbox` (jonas) and `darwinConfigurations.catbox` (monika). They
   set `networking.hostName`, `module.variables.userName = person.username` and
   `module.home.extraModules = [ person.home (person.<platform> or { }) ]`.
   `configurations/synology` builds `homeConfigurations.nasbox`.
1. `hosts/linux/default.nix` and `hosts/darwin/default.nix` import `../shared/default.nix`,
   `../shared/home-manager/{interface,user}.nix`, the matching `../shared/system/*.nix` and
   their own `account.nix`. `hosts/synology` imports only its own `home-manager/` and `nix/`.
1. Each platform appends profiles to `module.home.extraModules`: linux and darwin add
   `home/profiles/workstation.nix` (which imports `base.nix`) plus `linux.nix` or
   `darwin.nix`; nasbox imports `home/profiles/base.nix` plus `home/users/root.nix` directly.
   `hosts/shared/home-manager/user.nix` imports the list into
   `home-manager.users.<userName>`.
1. Module directories: `modules/common` is imported on every host via
   `hosts/shared/home-manager/base.nix` (`modulesFromDir`); `modules/linux` (minus
   `libvirt`) is imported into Home Manager on linux, `libvirt` at system level;
   `modules/darwin` (all modules, via `modulesFromDir`) on darwin. Person files toggle
   them, e.g. `home/users/jonas.nix` enables `aerospace` and `karabiner` on darwin.
1. `dev/flake-module.nix` (dev partition) exposes `packages.x86_64-linux.{nixbox,nasbox}` and
   `packages.aarch64-darwin.macbox` (no `catbox` package), so `nix build .#<host>` only
   works on the matching system.

## Host matrix

| Aspect | nixbox | macbox | catbox | nasbox |
| ------ | ------ | ------ | ------ | ------ |
| configuration kind | `nixosSystem` | `darwinSystem` | `darwinSystem` | `homeManagerConfiguration` |
| host tree | `hosts/linux` | `hosts/darwin` | `hosts/darwin` | `hosts/synology` |
| `hosts/shared` | yes | yes | yes | `home-manager/base.nix` only |
| person | jonas | jonas | monika | root |
| profiles | workstation, linux | workstation, darwin | workstation, darwin | base |
| `modules/common` | yes | yes | yes | yes |
| `modules/linux` | yes (HM, minus `libvirt`; `libvirt` at system level) | no | no | no |
| `modules/darwin` | no | yes (aerospace, karabiner enabled) | yes (none enabled) | no |
| agenix | yes | yes | yes | no (manual `age --decrypt` in `home/users/root.nix`) |

## CI

`.github/workflows/ci.yml` runs on pull requests targeting `master`, pushes to `master`,
and `workflow_dispatch`, with a per-ref `concurrency` group that cancels in-progress runs.
Every job sets `timeout-minutes` (hooks 30, changes 10, host builds 90, devshell builds 45)
and every job except `changes` installs Nix 2.33.0 through the local
`./.github/actions/setup-nix` action.

- `hooks` job (ubuntu): `nix develop --command bash -c "prek run --all-files"` and
  `version-check --check`. Runs on every trigger.
- `changes` job: `dorny/paths-filter` producing four outputs:
  - `dev`: `flake.nix`, `flake.lock`, `dev/**`.
  - `nixbox`: `flake.nix`, `flake.lock`, `configurations/linux/**`, `home/profiles/**`,
    `home/users/jonas.nix`, `hosts/linux/**`, `hosts/shared/**`, `modules/common/**`,
    `modules/linux/**`.
  - `darwin`: `flake.nix`, `flake.lock`, `configurations/darwin/**`, `home/profiles/**`,
    `home/users/{jonas,monika}.nix`, `hosts/darwin/**`, `hosts/shared/**`,
    `modules/common/**`, `modules/darwin/**`.
  - `nasbox`: `flake.nix`, `flake.lock`, `configurations/synology/**`,
    `home/profiles/base.nix`, `home/users/root.nix`, `hosts/shared/home-manager/**`,
    `hosts/synology/**`, `modules/common/**`, and `modules/linux/**` (which nasbox does
    not import).
- Gaps: no filter covers `lib.nix`, `assets/**`, `secrets/**`, `nix/**`,
  `modules/shared/**` or `packages/**`. A change to `assets/**` (p10k, mpv configs, sway
  files, opencode skills) or `lib.nix` triggers no host build.
- Build jobs (Cachix cache `eana`, passed to `setup-nix` as `cachix-name`) run when `hooks` passed and the relevant filter matched,
  or always on `workflow_dispatch`:
  - Build nixbox on ubuntu, after `free-disk-space`:
    `.#nixosConfigurations.nixbox.config.system.build.toplevel`
  - Build darwin on `macos-latest`, matrix `host: [macbox, catbox]` (`fail-fast: false`):
    `.#darwinConfigurations.<host>.system`
  - Build nasbox on ubuntu: `.#homeConfigurations.nasbox.activationPackage`
  - Build devshell (linux) on ubuntu: `.#devShells.x86_64-linux.default`
  - Build devshell (darwin) on `macos-latest`: `.#devShells.aarch64-darwin.default`

There is no `nix flake check` job. Devshell verification is the two explicit devshell
builds, gated by the `dev` filter.

## Dependency updates

`renovate.json5` extends `:enablePreCommit`, `:semanticCommits`, `config:recommended`,
`helpers:pinGitHubActionDigests` and `schedule:weekdays`; reviewer `@eana`, label
`dependencies`, timezone `Etc/UTC`, `platformAutomerge`, vulnerability alerts, and
`nix: { enabled: true }`. Rules: minor and patch updates are grouped (`dev-deps`) and
automerged; `pre-commit/pre-commit-hooks` updates (including majors) are automerged;
GitHub Actions are grouped and automerged. Lockfile maintenance runs weekly with automerge.

## Cross-unit couplings

- `modules/common` is shared by every host and drives the leaf modules: its
  `config.custom.theme` / `config.custom.fonts` options are read by `modules/linux`
  (waybar palette, foot font) and by kitty, nixvim and opencode inside `modules/common`.
- `configurations`, `hosts` and `home` form one chain: configurations pick the person file,
  hosts add profiles and, on linux and darwin, `hosts/shared/home-manager/user.nix` passes
  agenix paths in as `_module.args.sshSecretsPath` and `atuinSecretsPath` (read by
  `home/profiles/workstation.nix` for `module.ssh-client` and `module.atuin`) and sets
  `module.nixvim.copilotAuthProviderUrlFile` from the `ghe` secret.
- `assets` is consumed only through relative paths from modules: zsh (`.p10k.zsh`), opencode
  (skills, `snip/config.toml`, the `repo-wiki` package), sway (`mimeapps.list`, backgrounds)
  and mpv (configs).

## Units

| Unit | Summary |
| ---- | ------- |
| [configurations](configurations/index.md) | Per-platform flake-parts modules (`mkLinux`, `mkDarwin`, synology) that instantiate hosts from person files. |
| [hosts](hosts/index.md) | Shared base plus per-platform (linux, darwin, synology) system and Home Manager trees. |
| [modules/common](modules-common/index.md) | Shared Home Manager modules (shell, tmux, git/ssh/atuin, kitty, mpv, podman, nixvim, opencode). |
| [modules/linux](modules-linux/index.md) | Linux modules (sway desktop with waybar, foot, fuzzel, kanshi, avizo, gammastep; openra, mhalo, libvirt). |
| [modules/darwin](modules-darwin/index.md) | Darwin modules `aerospace` and `karabiner`, auto-imported, enabled per person. |
| [home](home/index.md) | Profiles (base, workstation, linux, darwin) and person files (jonas, monika, root) (diagrams: [linux/darwin](diagrams/home-wiring.svg), [synology](diagrams/home-wiring-synology.svg)). |
| [dev](dev/index.md) | Devshell, treefmt, pre-commit hooks, version-check, repo-wiki, repl. |
| [assets](assets/index.md) | Dotfiles and vendored opencode skills. |

`nix/` (binary-cache data), `modules/shared/` (`nix-cache.nix` system module) and
`packages/` (`aws-export-profile`) have no unit page; see
"Root files" above.
