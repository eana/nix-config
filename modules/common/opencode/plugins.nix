{
  pkgs,
  lib,
  contextMode,
  enableContextMode ? false,
  enableSnip ? false,
  enablePonytail ? false,
}:
let
  inherit (pkgs) callPackage;
  opencode-snip = callPackage ./packages/opencode-snip { };
  ponytail = callPackage ./packages/ponytail { };
in
{
  # context-mode is loaded as a plugin only, never also as an MCP server -
  # it then serves an empty tool list (upstream #623).
  plugin =
    # OpenCode V2 only accepts directories here; a file path is rejected with
    # "configured plugin path must be a directory". Point at the package root:
    # its package.json exports resolve ./server to opencode/plugin.js.
    lib.optionals enableContextMode [
      "${contextMode}/lib/context-mode"
    ]
    ++ lib.optionals enableSnip [
      "${opencode-snip}/lib/opencode-snip"
    ]
    ++ lib.optionals enablePonytail [
      "${ponytail}/.opencode/plugins"
    ];
}
