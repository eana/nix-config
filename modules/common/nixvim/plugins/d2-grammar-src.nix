{ pkgs }:

pkgs.fetchFromGitHub {
  owner = "ravsii";
  repo = "tree-sitter-d2";
  rev = "6268cff492e3e5579a30ae81feffbe7e222f0a04";
  hash = "sha256-73IiuhfbCgt+TgLXLOtsm9vbXXzjEuy/1HnYVnpqdjo=";
}
