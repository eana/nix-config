---
generated_commit: ca24f930e69939ede2d68ba4f36d0ae546ca9036
generated_at: 2026-12-30T14:41:00Z
source_paths:
  - modules/darwin
---

# modules/darwin

Darwin Home Manager modules: `aerospace` and `karabiner`. `hosts/darwin/default.nix` adds
`builtins.attrValues (lib.eana.modulesFromDir ../../modules/darwin)` to
`module.home.extraModules`, so every module here is imported automatically.
`home/users/jonas.nix` (`darwin.module`) enables aerospace with `modifier = "cmd"` and
`karabiner.enable = true`. `hosts/darwin/system/homebrew.nix` installs the `aerospace` and
`karabiner-elements` casks when the matching module is enabled.

## aerospace

Generates `~/.aerospace.toml` for the AeroSpace tiling window manager. The application
itself is installed as a Homebrew cask in `hosts/darwin/system/homebrew.nix`.

### Options (`interface.nix`)

- `enable`.
- `modifier` - string, default `"alt"`.
- `keybindings` - `attrsOf (either str (listOf str))`; the default is
  `defaultKeybindings // rescueKeybindings`. Setting it replaces the whole default set.
- `settings` - `types.attrs`, default `{ }`, deep-merged into the generated config.

Default keybindings (`<mod>` = `modifier`):

- `<mod>-shift-r` - reload config and show a notification (a list, so it does not run in
  a shell).
- `<mod>-enter` - kitty with `--directory ~` (`config.module.kitty.package or pkgs.kitty`).
- `<mod>-alt-t` - Telegram, launched from the `pkgs.telegram-desktop` binary because apps
  started with `open` are invisible to AeroSpace.
- `<mod>-ctrl-s` - interactive region screenshot copied to the clipboard
  (`/usr/sbin/screencapture -i -c`).
- `<mod>-ctrl-t` - interactive region screenshot, OCR to text, copied to the clipboard:
  `screencapture -i -c`, then `pkgs.pngpaste` reads the clipboard image, `pkgs.tesseract`
  OCRs it, and `/usr/bin/pbcopy` stores the text. Uses the clipboard because
  `screencapture -` is a file name, not stdout.
- `<mod>-alt-<arrow>` focus, `<mod>-shift-<arrow>` move (plain `<mod>-<arrow>` is left alone
  because Karabiner maps Home/End to cmd+arrows, see [karabiner](#karabiner)).
- `<mod>-1..7` workspace, `<mod>-shift-1..7` move window to workspace,
  `<mod>-ctrl-left/right` previous/next workspace with wrap-around.
- `<mod>-shift-space` toggle floating/tiling.

Rescue keybindings use fixed keys, independent of `modifier`: `cmd-shift-q` close,
`alt-tab` workspace back-and-forth, `alt-shift-tab` move workspace to next monitor,
`alt-c` / `alt-v` horizontal / vertical tiles, `alt-f` fullscreen, `alt-r` resize mode.
They exist because AeroSpace consumes any combo it binds, so cmd-based versions would
shadow macOS shortcuts (cmd-q, cmd-tab, cmd-c/v, cmd-f, cmd-r).

### Generated config (`default.nix`)

- `config-version = 2`, `start-at-login = true`.
- `default-root-container-layout = "tiles"`, `default-root-container-orientation = "auto"`,
  inner gaps 2, no outer gaps.
- Persistent workspaces 1 to 7.
- `on-window-detected` floats System Settings (`^com\.apple\.(SystemSettings|systempreferences)$`)
  and Calculator (`^com\.apple\.calculator$`).
- `mode.main.binding = cfg.keybindings`; resize mode: h/k `-50`, j/l `+50`, arrows resize
  width/height, enter/esc return to main.
- `recursiveUpdate baseSettings cfg.settings`, written with `pkgs.formats.toml`.

## karabiner

Moved here from `hosts/macbox/home-manager/karabiner.nix`. One option (`interface.nix`):
`enable` (`mkEnableOption`). `default.nix` builds a `karabiner.json` with one selected
profile (`virtual_hid_keyboard.keyboard_type_v2 = "ansi"`) and three
`complex_modifications` rules, applied top-down (first match wins):

1. AltGr chords (`right_option` mandatory): `c`, `v`, `r`, `t`, `d`, `page_up`, `page_down`
   -> same key with `control`; `a` -> `command`+`a`.
1. Windows-style Home and End: `right_option`/`left_option`+Home/End and `control`+Home/End
   -> `command`+Up/Down (start/end of document); bare Home/End -> `command`+Left/Right
   (start/end of line). The `right_option` variants are listed explicitly because rule 3
   rewrites the modifier.
1. Swap Right Option and Right Control, so bare RCtrl acts as Option and RCtrl+arrow /
   Backspace give native word operations.

`mkBinding` and `mkRule` build the manipulators. HACK: Karabiner-Elements rewrites
`karabiner.json` at runtime and refuses a read-only store symlink, so instead of `home.file`
the activation script `installKarabinerConfig` (after `writeBoundary`) copies the file to
`~/.config/karabiner/karabiner.json` and makes it writable on every switch. TODO: drop once
Karabiner-Elements supports a read-only config.

## Related pages

- [hosts](../hosts/index.md) - darwin import, Homebrew casks.
- [home](../home/index.md) - `users/jonas.nix` enables the modules.
- [modules/common](../modules-common/index.md) - the kitty module used for the terminal binding.
