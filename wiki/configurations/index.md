---
generated_commit: ca24f930e69939ede2d68ba4f36d0ae546ca9036
generated_at: 2026-12-30T14:41:00Z
source_paths:
  - configurations
---

# configurations

Thin flake-parts modules, imported by hand from `flake.nix`, one per platform. Each binds
a machine name to a platform host directory and a person file. They contain no host logic;
system assembly lives in `hosts/<platform>/default.nix`.

## Key files

| File | Defines |
| ---- | ------- |
| `configurations/linux/flake-module.nix` | `flake.nixosConfigurations.nixbox` via `inputs.nixpkgs.lib.nixosSystem`. |
| `configurations/darwin/flake-module.nix` | `flake.darwinConfigurations.{macbox,catbox}` via `inputs.nix-darwin.lib.darwinSystem`. |
| `configurations/synology/flake-module.nix` | `flake.homeConfigurations.nasbox` via `inputs.home-manager.lib.homeManagerConfiguration`. |

`flake.nix` imports all three explicitly. Only `x86_64-linux` and `aarch64-darwin` are in
`systems`.

## Person files

`linux` and `darwin` use a local helper (`mkLinux` / `mkDarwin`) taking `hostName` and
`person = import ../../home/users/<name>.nix`. A person file is a plain attrset with
`username`, `home` and optional `linux` / `darwin` Home Manager modules. The helper adds an
inline module setting `networking.hostName = hostName`,
`module.variables.userName = person.username` and
`module.home.extraModules = [ person.home (person.<platform> or { }) ]`.

| Attribute | Helper | Person |
| --------- | ------ | ------ |
| `nixosConfigurations.nixbox` | `mkLinux` | `jonas` |
| `darwinConfigurations.macbox` | `mkDarwin` | `jonas` |
| `darwinConfigurations.catbox` | `mkDarwin` | `monika` |

## nixbox

- Arguments: `{ eanaLib, inputs, ... }`. `mkLinux` also accepts extra `modules ? [ ]`.
- No `system` and no `pkgs` argument is passed; the platform comes from
  `nixpkgs.hostPlatform = "x86_64-linux"` in `hosts/linux/nix/default.nix`.
- Modules: `../../hosts/linux/default.nix`, `inputs.disko.nixosModules.disko`,
  `inputs.agenix.nixosModules.default`, `inputs.home-manager.nixosModules.home-manager`,
  `inputs.nix-index-database.nixosModules.nix-index`, plus the person inline module.
- `specialArgs = { inherit inputs; lib = eanaLib; }`.

## macbox and catbox

- Arguments: `{ eanaLib, inputs, ... }`.
- `pkgs = import inputs.nixpkgs { system = "aarch64-darwin"; config.allowUnfree = true; }`.
- Adds overlay `workaroundForAtuinDarwinCheck` to that `pkgs` import. It overrides `atuin`
  with `doCheck = false` because the atuin e2e test hangs on unsandboxed darwin builds.
  Upstream fix is NixOS/nixpkgs `34f4a531e8fb` (PR #574509), not yet in the pinned
  channel. Remove the overlay once the pinned nixpkgs contains it.
- Modules: `../../hosts/darwin/default.nix`, `inputs.agenix.nixosModules.default`,
  `inputs.home-manager.darwinModules.home-manager`,
  `inputs.nix-homebrew.darwinModules.nix-homebrew`, and the person inline module. The user
  account itself is defined in `hosts/darwin/account.nix`.
- `specialArgs = { inherit inputs; lib = eanaLib; }`.

## nasbox

- Arguments: `{ inputs, ... }`.
- `pkgs = import inputs.nixpkgs { system = "x86_64-linux"; config.allowUnfree = true; }`.
- Not person-parameterized: `hosts/synology/home-manager/default.nix` imports
  `home/users/root.nix` itself.
- Modules: `../../hosts/synology/default.nix` and an inline
  `{ nixpkgs.config.allowUnfree = true; }`.
- `extraSpecialArgs = { inherit inputs; nixvimInput = inputs.nixvim; }`. No `lib`
  override; `hosts/synology/home-manager/default.nix` binds
  `eanaLib = import ../../../lib.nix { lib = inputs.nixpkgs.lib; }` (a plain attrset, so
  there is no `lib.eana` there).

## eanaLib

`flake.nix` defines `eana = import ./lib.nix { lib = inputs.nixpkgs.lib; }` and
`eanaLib = inputs.nixpkgs.lib.extend (_: _: { inherit eana; })`, and exposes it to
flake modules with `_module.args.eanaLib`. nixbox, macbox and catbox pass the extended lib as
`specialArgs.lib`, which makes `lib.eana.modulesFromDir` available in host modules.

## Outputs

`dev/flake-module.nix` turns these attributes into packages:

- x86_64-linux: `nixbox = self.nixosConfigurations.nixbox.config.system.build.toplevel`,
  `nasbox = self.homeConfigurations.nasbox.activationPackage`.
- aarch64-darwin: `macbox = self.darwinConfigurations.macbox.system`. catbox has no
  package output.

## Notes

- `allowUnfree`: macbox and catbox set it in the `pkgs` import; nasbox sets it in the `pkgs` import and
  again inline; nixbox sets it through `hosts/shared/nix/default.nix`.
- The darwin configurations are the only ones with a package overlay: the atuin `doCheck = false`
  workaround described above.
- nasbox is a Home Manager configuration, so its buildable output is `activationPackage`.
- `nixvimInput = inputs.nixvim` is passed as a special argument on all three hosts (here for
  nasbox, in `hosts/{linux,darwin}/home-manager/default.nix` for the others), but no module
  in the repo reads it. Hosts import `inputs.nixvim.homeModules.nixvim` directly.

## Related pages

- [hosts](../hosts/index.md)
- [dev](../dev/index.md)
