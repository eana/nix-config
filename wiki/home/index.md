---
generated_commit: ca24f930e69939ede2d68ba4f36d0ae546ca9036
generated_at: 2026-12-30T14:41:00Z
source_paths:
  - home
---

# home

Home Manager configuration split into profiles (what a machine role gets) and people (who
uses it). `home/profiles/*.nix` are ordinary Home Manager modules; `home/users/*.nix` are
plain attrsets `{ username; home; linux?; darwin?; }` whose values are Home Manager modules.

![Home Manager wiring](../diagrams/home-wiring.svg)

synology (nasbox) has no `extraModules` list; it imports directly:

![synology Home Manager wiring](../diagrams/home-wiring-synology.svg)

| Host | Profiles (from `hosts/<platform>`) | Person (from `configurations/` or host) |
| ---- | ---------------------------------- | --------------------------------------- |
| nixbox | `workstation.nix` (imports `base.nix`), `linux.nix` | `jonas.nix`: `home` + `linux` |
| macbox | `workstation.nix` (imports `base.nix`), `darwin.nix` | `jonas.nix`: `home` + `darwin` |
| catbox | `workstation.nix` (imports `base.nix`), `darwin.nix` | `monika.nix`: `home` + `darwin` |
| nasbox | `base.nix` | `root.nix`: `home` |

On linux and darwin everything is collected in `module.home.extraModules` and imported by
`hosts/shared/home-manager/user.nix` into `home-manager.users.<username>`. The host files
also add the nixvim HM module and the module directories (see [hosts](../hosts/index.md)).
nixbox adds `modules/common` plus `modules/linux` minus `libvirt` (a NixOS module); macbox
and catbox add `modules/common`, all of `modules/darwin` (aerospace, karabiner),
`file-associations.nix` and `nightlight.nix`; nasbox adds only `modules/common` and the
nixvim module. Only linux and darwin pass `sshSecretsPath` and `atuinSecretsPath`.

## profiles/base.nix (every user)

- `home.stateVersion = "26.05"`, `LESS = "-iXFR"`.
- direnv with nix-direnv; nh with `flake = "/etc/nixos"` and weekly `clean`; ssh-agent.
- Packages: axel, tree, unzip, fzf, lazygit, tig, fastfetch, age, sops.
- `module.git` (enabled, ghq root `~/repos`), `module.gpg-agent`, `module.nixvim`
  (`wrapColumn = 120`), `module.tmux`, `module.zsh`.

`/etc/nixos` only exists on nixbox, but every user inherits the nh setting.
`hosts/shared/home-manager/user.nix` also sets `home.enableNixpkgsReleaseCheck = false`
on linux and darwin.

## Profiles

- `profiles/workstation.nix` (nixbox, macbox, catbox) - imports `./base.nix`; arguments
  `sshSecretsPath ? null`, `atuinSecretsPath ? null`.
  Packages fd, lsof, wget, zip, inetutils, net-tools, mpg123, prek, ripgrep, git-absorb,
  jaq, jq, xh, d2, telegram-desktop. Session variables `BUILDKIT_PROGRESS = plain`,
  `TERM = xterm-256color`. `custom.theme = "gruvbox"`. Modules:
  - `atuin` - sync to `https://atuin.eana.win`, `credentialsFile = atuinSecretsPath`,
    `sync_frequency = "10m"`, `search_mode = "fuzzy"`.
  - `kitty` - font size 15; shift+enter and ctrl+enter send CSI-u sequences
    (`\x1b[13;2u`, `\x1b[13;5u`); PC-style keybindings matching the Karabiner remap
    (`modules/darwin/karabiner`): opt+left/right and cmd+left/right send readline
    start/end sequences, opt+d and opt+delete kill a word forward (`\ed`), opt+backspace
    sends ESC DEL (word back), opt+cmd+s unbinds the macOS secure keyboard entry toggle.
  - `opencode` - `package = pkgs.opencode`, playwright, garmin, ponytail enabled,
    `skills.enabled = [ ]`.
  - `podman`.
  - `ssh-client` - `secretsFile = sshSecretsPath`, explicit `KexAlgorithms`.
  - A comment documents the Ollama split: CLI plus remote server on Linux, local server on
    Darwin.
- `profiles/linux.nix` (nixbox) - `systemd.user.startServices = "sd-switch"`; user services
  copyq, telegram, `bluetooth-applet` (blueman), swaynag-battery; GTK theme Yaru
  prussiangreen and dconf font settings; packages including firefox, google-chrome, ollama,
  awscli2, proton-vpn, freetube, gthumb, iproute2, cantarell-fonts, oath-toolkit,
  fuse-emulator, nix-tree and `aws-export-profile` (built via `pkgs.callPackage` from
  `packages/aws-export-profile`); `LIBGL_ALWAYS_INDIRECT = 1`,
  `OLLAMA_HOST = "macbox.local:11434"`. Enables the nine Home Manager modules from
  `modules/linux` (avizo, foot, fuzzel, gammastep, kanshi, mhalo bound to
  `Mod4+Shift+m`, openra `red-alert` with pinned AppImage and icon hashes, sway with a
  background image and `swaylock.settings.indicator-radius = 45`, waybar `systemdIntegration`) plus
  `module.mpv` from `modules/common` (mpv with the mpvDLNA script).
- `profiles/darwin.nix` (macbox, catbox) - `module.mpv.enable = true`; Home Manager's
  own `services.ollama` (there is no repo ollama module) with `OLLAMA_FLASH_ATTENTION`,
  `OLLAMA_KV_CACHE_TYPE = q8_0`, `OLLAMA_NUM_PARALLEL = 1` and
  `OLLAMA_MAX_LOADED_MODELS = 1`; packages cmake, mas, maccy, procps, iproute2mac.

## People

- `users/jonas.nix` - `home`: `module.git.identity = "personal"` with identity
  `personal` (name, email, `key`, `sshKey = "~/.ssh/id_ed25519"`). `darwin`:
  `module.aerospace` (`modifier = "cmd"`) and `module.karabiner.enable = true` (these two
  flags also gate the matching homebrew casks in `hosts/darwin/system/homebrew.nix`).
  No `linux` attribute.
- `users/monika.nix` - empty `home`; `darwin` adds package `brave`. Aerospace and
  karabiner stay disabled.
- `users/root.nix` (nasbox) - `home`: `programs.home-manager.enable`; `module.atuin` with
  sync to `https://atuin.eana.win` and credentials at
  `~/.local/share/atuin/atuin-credentials` (`sync_frequency = "10m"`,
  `search_mode = "fuzzy"`); `module.git.identities.default` with
  `sshKey = "~/.ssh/id_ed25519_git"` and `pathPatterns = [ "~/repos/**" ]`; 15 NAS tools
  (for example iftop, iotop, nethogs, iperf, sysstat, zmap, dnsutils, lsof).

### atuin login without systemd (HACK)

DSM provides no working root `systemd --user`, so `root.nix` defines
`home.activation.atuinLogin` (`entryAfter [ "writeBoundary" ]`), which:

1. creates the credentials directory;
1. removes `atuin.eana.win` from `/etc/hosts` and appends `192.168.0.145 atuin.eana.win`;
1. decrypts `secrets/atuin.age` with `age --decrypt -i /etc/age/keys.txt`;
1. sets the credentials file to mode 0400;
1. runs `atuin login` with the parsed username, password and key if `atuin status` fails.

The TODO says to drop this and return to agenix plus the atuin-login user service once DSM
has a working root `systemd --user`.

## Related pages

- [hosts](../hosts/index.md)
- [modules/common](../modules-common/index.md)
- [modules/linux](../modules-linux/index.md)
- [modules/darwin](../modules-darwin/index.md)
