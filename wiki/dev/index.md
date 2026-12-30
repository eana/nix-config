---
generated_commit: ca24f930e69939ede2d68ba4f36d0ae546ca9036
generated_at: 2026-12-30T14:41:00Z
source_paths:
  - dev
---

# dev

Development tooling: devshell, formatters, pre-commit hooks, the version-pin checker, the
repo-wiki tools, and a repl helper.

## dev/flake.nix and dev/flake.lock

A separate dev-only flake ("Dependencies for development purposes") whose only input is
`dev-flake` (`github:terlar/dev-flake`); `outputs = _: { }`. `dev/flake.lock` pins it.
The root `flake.nix` imports `flake-parts.flakeModules.partitions` and defines
`partitions.dev` with `extraInputsFlake = ./dev` and
`module.imports = [ ./dev/flake-module.nix ]`. `partitionedAttrs` routes `apps`,
`checks`, `devShells`, `formatter` and `packages` to the `dev` partition, which keeps
dev-only inputs out of the main flake's eval and lock closure.

## dev/flake-module.nix

Imports `inputs.dev-flake.flakeModule`, sets `dev.name = "devbox"`, and in `perSystem`:

- `_module.args.pkgs = import inputs.nixpkgs { inherit system; config.allowUnfree = true; }`.
  The comment says this must be a module argument, not a let binding, so dev-flake's
  devshell submodule resolves pkgs through the module system.
- `version-check` (let binding):
  `writeShellScriptBin "version-check" ''exec ${pkgs.python3}/bin/python3 ${./version-check.py} "$@"''`.
- `repo-wiki` (let binding):
  `pkgs.callPackage ../modules/common/opencode/packages/repo-wiki { }` - the same package
  the opencode Home Manager module installs, so the devshell can index this repo.
- `treefmt = import ./treefmt.nix { inherit pkgs; }`,
  `pre-commit = import ./hooks.nix { inherit pkgs lib version-check; }`.
- `packages`: `agenix` (from the agenix input), `pre-commit`
  (`config.pre-commit.settings.package`), `pre-commit-install`
  (`prek install -f --hook-type pre-commit --hook-type pre-push --hook-type commit-msg`),
  `version-check`, `repo-wiki`, plus `nixbox` and `nasbox` on x86_64-linux and `macbox`
  on aarch64-darwin (each via `lib.optionalAttrs`).
- `apps.formatter` - runs `${config.treefmt.build.wrapper}/bin/treefmt`, because the
  flake-parts `formatter` output cannot be used with `nix run`.
- `devshells.default`:
  - the pre-commit installation script is wrapped in `mkForce` with `" install -c "`
    replaced by `" install -f -c "`;
  - `NIX_USER_CONF_FILES = ./nix.conf`;
  - packages `cachix`, `deadnix`, `nixfmt`, `nix-prefetch-github`, `python3`, `statix`,
    plus `version-check` and `repo-wiki`. `cachix` is installed on every supported
    system, not just x86_64-linux;
  - commands `repl` (`nix repl --file` on `repl.nix`) and `pre-commit` (execs `prek`).

## dev/treefmt.nix

Programs (inside a `keep-sorted` block): `keep-sorted`, `mdformat` (with the
`mdformat-frontmatter` plugin), `nixfmt` (`pkgs.nixfmt`), and `stylua` (spaces, width 2).

`mdformat` excludes only `**/SKILL.md`. The frontmatter plugin keeps YAML frontmatter in
`wiki/` pages intact, so wiki pages are formatted rather than excluded. `SKILL.md` files
are still skipped because mdformat would reflow their bodies and re-serialize their
frontmatter.

## dev/hooks.nix

`package = mkForce pkgs.prek`. The file was named `dev/pre-commit.nix` before the
`chore(dev): rename pre-commit hook module` commit. Hooks:

- `check-json`, `check-xml`, `end-of-file-fixer` (excluding `\.age$`), and
  `check-merge-conflict` (`entry` is `check-merge-conflict` from
  `pkgs.python312Packages.pre-commit-hooks`, `types = [ "text" ]`).
- `conform` - enabled, running on `commit-msg`. Rules live in `.conform.yaml` at the repo
  root: conventional commits with types `feat`, `fix`, `build`, `chore`, `ci`, `docs`,
  `perf`, `refactor`, `style`, `test`; scopes `module`, `deps`, `devshell`,
  `configurations`, `home`, `hosts`, `secrets`, `assets`, `flake`; header length 60,
  lowercase, imperative, no trailing period; description length 60.
- `version-check` - `entry = "${version-check}/bin/version-check --hook"`,
  `pass_filenames = false`, `always_run = true`, stage `pre-push`.
- `d2-render` - matches `(^|/)diagrams/.*\.d2$`. A `writeShellApplication` loops over the
  files and runs `d2 --layout elk --sketch --theme 1 "$file"`, then `chmod 644` on the
  sibling `.svg` because d2 writes SVGs with mode 0600. Both the `.d2` and rendered
  `.svg` are committed.

## dev/version-check.py

Finds and updates version pins in `**/*.nix` under `modules`, `home`, `configurations`
and `hosts` (relative to the git root). Pins elsewhere, such as `dev/` and `flake.nix`,
are not scanned. `EXCLUDES = [("anomalyco", "opencode")]`.

- `fetchFromGitHub` blocks: `rev` matching `^v[0-9]` or starting with `release-` is a
  release; a 40-character hex `rev` is a commit (latest = `git ls-remote <url> HEAD`);
  other formats and `#` revs are skipped. Block matching tolerates one level of nested
  braces so Nix interpolations do not truncate the match before the hash.
- Release-tag selection is now semver-aware (commit `77136bf`,
  `fix(devshell): sort version tags semantically`), not a plain reverse string sort:
  - `TAG_RE` only accepts `v<dot-separated-numbers>` or `release-<dot-separated-numbers>`,
    with an optional `-<suffix>` marking a pre-release. A tag that does not match this
    (for example a `pkg/go/v1.2.3`-style namespaced tag) is dropped entirely, which is
    how a different tag prefix is ignored.
  - The current pin's tag is parsed first; candidates are kept only when their prefix
    (`v` or `release-`) matches the pin's prefix.
  - A candidate that is a pre-release is skipped unless the current pin is itself a
    pre-release, so a stable pin is never bumped to a pre-release.
  - Remaining candidates are compared as numeric tuples (`(1, 10) > (1, 9)`), not as
    text, with non-pre-release tags preferred over pre-release tags at the same version.
  - After picking the best candidate, it is compared back against the current pin's own
    `(numeric_parts, non-prerelease)` tuple; if the candidate is not greater or equal,
    the function returns the current tag unchanged instead of ever suggesting an older
    tag.
- npm pins from `registry.npmjs.org/<pkg>/-/<pkg>-<ver>.tgz` URLs in `fetchurl` blocks.
  `${pname}` / `${version}` interpolation is resolved from the surrounding Nix text;
  latest comes from the registry `latest` endpoint.
- Up to 16 concurrent queries; 15 s timeouts.
- Updates prefetch with `nix-prefetch-github` / `nix-prefetch-url`, convert to SRI with
  `nix hash convert`, then rewrite only the nearest matching rev/version and hash block.
  For npm pins the hash is replaced and the `fetchurl` block spliced back before the
  `version` attribute is rewritten, so the earlier version edit cannot shift offsets and
  corrupt the block.
- Modes: `--check` (implies dry run, never writes, exit 1 if any pin is outdated),
  `--hook` (writes, exit 1 if it updated anything), `-n/--dry-run` (report only), or no
  flag (writes, exit 0). `--check` and `--hook` are in a mutually exclusive group. Query
  and hash errors are reported but never block a push.

## dev/repl.nix

Loads the flake with `builtins.getFlake (toString ../.)` and returns it extended with
`b = builtins`, `system` (default `builtins.currentSystem`), `lib`, `pkgs`
(`legacyPackages.${system}`) and `inputs`.

## dev/nix.conf

`experimental-features = nix-command flakes`. Also used as `extraOptions` by
`hosts/shared/nix` and `hosts/synology/nix`.

## Related pages

- [configurations](../configurations/index.md)
- [modules/common](../modules-common/index.md) - defines the `repo-wiki` package.
