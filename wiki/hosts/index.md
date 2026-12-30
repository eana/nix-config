---
generated_commit: ca24f930e69939ede2d68ba4f36d0ae546ca9036
generated_at: 2026-12-30T14:41:00Z
source_paths:
  - hosts
---

# hosts

Per-platform assembly. Host directories are named after the platform, not the machine:
`hosts/linux` (nixbox), `hosts/darwin` (macbox, catbox) and `hosts/synology` (nasbox). Each
has a `default.nix` that lists its modules. The directories are person-agnostic: the
machine hostname, `module.variables.userName` and the person's Home Manager modules are
injected by `configurations/<platform>/flake-module.nix` (see
[configurations](../configurations/index.md)). `hosts/shared/` is the common base for
linux and darwin; synology uses only `hosts/shared/home-manager/base.nix`.

## Shared tree (`hosts/shared/`)

`hosts/shared/home-manager/base.nix` is not imported by `default.nix`; it is a function
`{ inputs, modulesFromDir, modulesDir }` returning `[ inputs.nixvim.homeModules.nixvim ]`
plus every module from `modulesDir`. All three platforms call it with
`modulesDir = modules/common` (linux from `home-manager/default.nix`, darwin from
`default.nix`, synology from `home-manager/default.nix`).

`hosts/shared/default.nix` imports six files:

- `home-manager/default.nix` - `backupFileExtension = "backup"`, `useGlobalPkgs`,
  `useUserPackages`.
- `nix/default.nix` - imports `modules/shared/nix-cache.nix` (which reads the canonical
  cache list from top-level `nix/cache.nix`); `trusted-users` = root and
  `userName`, plus `@wheel` on Linux; `extraOptions` from `dev/nix.conf`; GC on Darwin
  `interval.Hour = 3` with `--delete-older-than 14d`, on Linux `dates = "12:12"` with no age
  option; `allowUnfree`. No `doCheckByDefault` hack remains on any host.
- `secrets.nix` - the agenix secrets (see below).
- `system/environment.nix` - `EDITOR = nvim`.
- `system/packages.nix` - a list of 10 fonts.
- `variables.nix` - declares `module.variables` with defaults `dnsServers = [ "192.168.0.145" ]`,
  `fallbackDns = [ "1.1.1.1" "9.9.9.9" ]`, `userName` (`nonEmptyStr`, no default; set
  by the configuration from the person file), `timeZone = "Europe/Stockholm"`, `knownNetworkServices = [ "Wi-Fi" ]`; sets `time.timeZone`.

Not imported by `shared/default.nix`; linux and darwin import them explicitly:

- `shared/home-manager/interface.nix` - declares `module.home.extraModules`
  (`listOf deferredModule`, default `[ ]`): the Home Manager modules composed for the host
  user (profiles, platform modules, person modules).

- `shared/home-manager/user.nix` - defines `home-manager.users.<userName>` with
  `imports = module.home.extraModules`, `home.enableNixpkgsReleaseCheck = false`,
  `_module.args.{sshSecretsPath,atuinSecretsPath}` from the agenix `ssh-hosts` / `atuin`
  paths, and `module.nixvim.copilotAuthProviderUrlFile` from the `ghe` secret.

- `shared/system/linux.nix` - NetworkManager, passwordless `nixos-rebuild` via
  `security.sudo.extraRules`.

- `shared/system/darwin.nix` - `networking.knownNetworkServices` from variables,
  passwordless `darwin-rebuild` via `security.sudo.extraConfig`.

## hosts/linux (NixOS, x86_64-linux; nixbox)

`default.nix` imports `shared/default`, `shared/home-manager/{interface,user}`,
`shared/system/linux`, `account.nix`, `disko.nix`, `hardware-configuration.nix`
(generated), `home-manager`, `nix`, the eleven `system/*.nix` files (including
`system/gdm.nix`), and `modules/linux/libvirt/default.nix`. It sets
`age.identityPaths = [ "/etc/age/keys.txt" ]`, extra groups `video` and `ydotool` for the
user, `users.defaultUserShell = pkgs.zsh`, `hardware.nvidiaPrime.enable`, US console keymap,
`en_US.UTF-8`, `i18n.inputMethod.enabled = null`,
`module.libvirt = { enable = true; user = <userName>; gui.enable = true; platformCpu = "intel"; }`
and `system.stateVersion = "24.05"`.

- `account.nix` - `users.users.<userName>` with `isNormalUser`, `home = /home/<userName>`,
  group `wheel`.

- `nix/default.nix` - `nixpkgs.hostPlatform = "x86_64-linux"`.

- `disko.nix` - `/dev/nvme0n1` GPT: ESP (`EF00`, vfat, `/boot`, `umask=0077`) and LUKS
  `nixos` (`allowDiscards`) holding btrfs (`-f`) subvolumes `@` (`/`), `@home`, `@nix`,
  `@snapshots` (`/.snapshots`), `@log` (`/var/log`). Mount options
  `rw,noatime,discard=async,space_cache=v2,commit=120`, `compress=zstd:1`; `@nix` uses
  `compress-force=zstd:1`.

- `system/gdm.nix` - a `systemd.tmpfiles` `L+` rule linking `system/monitors.xml` to
  `/run/gdm/.config/monitors.xml`.

- `system/boot.nix` - btrfs support, `linuxPackages_latest`, systemd-boot,
  `efi.canTouchEfiVariables`.

- `system/networking.nix` - firewall off (hostname comes from the configuration), IPv6 off, NetworkManager with two
  dispatcher scripts: wifi/wired exclusivity, and `per-ssid-dns` (wifi only, on `up` or
  `connectivity-change`; reads `/run/agenix/home-ssid`, exits 1 if unreadable; sets
  `ipv4.dns` from `dnsServers` or `fallbackDns` with `ipv4.ignore-auto-dns yes`).

- `system/nvidia.nix` - option `hardware.nvidiaPrime.enable`; Prime with
  `nvidiaBusId = "PCI:1:0:0"`, `intelBusId = "PCI:0:2:0"`, `open = false`, modesetting,
  power management, `videoDrivers = [ "nvidia" ]`. The bus ID comment shows a plain
  `$ nix-shell -p pciutils ...` command instead of a prompt glyph.

- `system/services.nix` - weekly fstrim, avahi (nssmdns4, openFirewall), blueman, GDM with
  `defaultSession = "sway"`, GNOME desktop manager, printing (`canon-cups-ufr2`), libinput,
  dbus, openssh, logind `HandleLidSwitchExternalPower = "ignore"`, gcr-ssh-agent off,
  journald size limits 100M.

- `system/packages.nix` - programs: sway, ydotool, zsh, `ssh.startAgent`,
  `nix-index-database.comma`; `niri` and `dms-shell` disabled; packages blueman, curl,
  gparted, zsh-powerlevel10k; `fonts.enableDefaultPackages`.

- `system/environment.nix` - `MOZ_ENABLE_WAYLAND = 1`, `SSH_ASKPASS` forced empty,
  `wordlist.enable`, and `/etc/security/faillock.conf` with `deny = 0`.

- `system/security.nix` - PAM service `swaylock`, `fprintAuth = false`.

- `system/audio.nix` - blacklists `snd_soc_avs`, all firmware, rtkit, pipewire with pulse.

- `system/hardware.nix` - bluetooth profiles, graphics.

- `system/virtualization.nix` - `nix-ld` with graphics libraries, `zramSwap` 50 percent.

- `home-manager/default.nix` - appends to `module.home.extraModules`:
  `home/profiles/workstation.nix`, `home/profiles/linux.nix`, the nixvim HM module and all
  `modules/common` (via `hosts/shared/home-manager/base.nix`), and all `modules/linux`
  except `libvirt`; `extraSpecialArgs = { inputs; nixvimInput; }`.

## hosts/darwin (nix-darwin, aarch64-darwin; macbox, catbox)

`default.nix` imports `shared/default`, `shared/home-manager/{interface,user}`,
`shared/system/darwin`, `account.nix`, `home-manager`, `nix` and
`system/{defaults,dns-switcher,environment,homebrew,packages}`. It appends to
`module.home.extraModules`: `home/profiles/workstation.nix`, `home/profiles/darwin.nix`,
`./home-manager/file-associations.nix`, `./home-manager/nightlight.nix`, every module in
`modules/darwin` (aerospace, karabiner) and the nixvim module plus `modules/common` via
`base.nix`. It sets `age.identityPaths = [ "/etc/age/keys.txt" ]`,
`services.openssh.enable = true`,
`configurationRevision = inputs.self.rev or inputs.self.dirtyRev or null` and
`system.stateVersion = 6`.

- `account.nix` - `system.primaryUser = <userName>` and
  `users.users.<userName> = { name; home = /Users/<userName>; }`.

- `nix/default.nix` - `nixpkgs.hostPlatform = "aarch64-darwin"`,
  `home-manager.useGlobalPkgs = true` (also set in the shared tree).

- `system/defaults.nix` - `system.keyboard` remap plus `system.defaults` for
  NSGlobalDomain, dock, finder, trackpad, loginwindow, screensaver, menu clock,
  ActivityMonitor, `LSQuarantine = false`, no automatic macOS updates, WindowManager,
  screencapture and spaces; `power.sleep.{display,computer} = "never"`.

- `system/dns-switcher.nix` - launchd daemon (`KeepAlive`, log `/var/log/dns-switcher.log`)
  running a shell loop every 5 seconds. It detects the home network by gateway MAC (secret
  `home-gateway-mac`, with legacy SSID fallback) and sets DNS on the first
  `knownNetworkServices` entry with `networksetup`, re-pinning on drift. The MAC is masked in
  logs. Two `HACK` comments: `wait4path /nix/store` (APFS volume mount race) and the macOS
  26 SSID removal.

- `system/environment.nix` - `pathsToLink = [ "/Applications" ]` and an activation script
  aliasing apps into `/Applications/Nix Apps` with `mkalias`. System apps are collected with
  `find -type l` over the `buildEnv` (they are symlinks); Home Manager app bundles are
  instead scanned as `<user home>/Applications/Home Manager Apps/*.app` because home-manager
  materializes them as real directories. A `HACK`/`TODO` comment marks that hand-rolled
  scan for removal once nix-darwin or home-manager provides an equivalent alias farm.

- `system/homebrew.nix` - nix-homebrew (`user = <userName>`, `mutableTaps = false`, taps
  pinned from the `homebrew-core`, `homebrew-cask`, `nikitabobko-tap` inputs) and homebrew
  with casks firefox, google-chrome, markedit, protonvpn, vlc, xnviewmp, plus feature casks
  `aerospace` and `karabiner-elements` added only when the user's Home Manager
  `module.aerospace.enable` / `module.karabiner.enable` is true; `masApps.Bitwarden`; only
  `nikitabobko/tap` is trusted. `onActivation.upgrade = true` and `greedyCasks = true` (so
  `auto_updates` casks such as google-chrome, protonvpn and vlc upgrade too). `onActivation.cleanup` is
  `"uninstall"`, not `"zap"`: `zap` needs Full Disk Access that the root-chain
  `sudo --user=<owner> ... brew bundle` cannot hold, so it aborted mid-uninstall and left
  Caskroom receipts. `uninstall` drops the bundle and receipt but keeps user data; a
  `HACK`/`TODO` says to restore `zap` if brew ever runs outside the root chain.

- `system/packages.nix` - home-manager, m-cli, mkalias, nightlight, zsh-powerlevel10k.

- `home-manager/default.nix` - only `extraSpecialArgs = { inputs; nixvimInput; }`; module
  composition moved to `default.nix` and `shared/home-manager/user.nix`.

- `home-manager/file-associations.nix` - adds `pkgs.duti` and writes `~/.duti.conf` binding
  XnViewMP (`com.xnview.XnView`) as default handler for image UTIs (`public.jpeg`,
  `public.png`, `public.tiff`, `com.compuserve.gif`, `com.microsoft.bmp`, `public.heic`,
  `public.webp`, `public.avif`, `public.jpeg-2000`, `com.truevision.tga-image`). Bindings are
  by UTI so extension casing never diverges. A `writeBoundary`-after activation script runs
  `duti ~/.duti.conf`.

- `home-manager/nightlight.nix` - options `eana.nightShift.{start,end}` (defaults `19:00` and
  `9:00`) and a launchd agent `com.eana.night-shift`.

## hosts/synology (Synology NAS, standalone Home Manager; nasbox)

`default.nix` imports only `./home-manager` and `./nix` and sets
`home.stateVersion = "26.05"`. Uses only `hosts/shared/home-manager/base.nix`; no agenix.

- `nix/default.nix` - imports `modules/shared/nix-cache.nix`; `nix.package = pkgs.nix`;
  `trusted-users = [ "root" ]`; `extraOptions` from `dev/nix.conf`; `allowUnfree`.
- `home-manager/default.nix` - imports `home/profiles/base.nix`, `person.home` from
  `home/users/root.nix`, nixvim and all `modules/common` via `base.nix` (passing
  `modulesFromDir` from a locally imported `lib.nix`); `home.username = person.username`
  (`root`), `home.homeDirectory = "/root"`.

## Secrets (agenix)

`hosts/shared/secrets.nix` declares `home-ssid`, `home-gateway-mac`, `ssh-hosts`, `atuin` and `ghe`,
each `file = ../../secrets/<name>.age`, `mode = "0400"`, owned by `module.variables.userName`,
group `staff` on Darwin and `users` on Linux.

- Only linux and darwin import it (via `shared/default.nix`).
- `shared/home-manager/user.nix` gives Home Manager `config.age.secrets.ssh-hosts.path` and `config.age.secrets.atuin.path`
  as `_module.args.sshSecretsPath` / `atuinSecretsPath`, and passes
  `config.age.secrets.ghe.path` to `module.nixvim.copilotAuthProviderUrlFile`.
- `ghe` holds one line, `https://<host>/`, the GitHub Enterprise auth provider URL for
  copilot.lua.
- System scripts read `/run/agenix/home-ssid` (linux) and
  `/var/run/agenix/{home-gateway-mac,home-ssid}` (darwin).
- Both platforms set `age.identityPaths = [ "/etc/age/keys.txt" ]`.
- Because the declaration is shared, linux also decrypts `home-gateway-mac`, but nothing on
  linux reads it.

## Related pages

- [configurations](../configurations/index.md)
- [home](../home/index.md)
- [modules/common](../modules-common/index.md), [modules/linux](../modules-linux/index.md),
  [modules/darwin](../modules-darwin/index.md)
