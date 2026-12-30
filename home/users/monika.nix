{
  username = "monika";

  home = { };

  darwin =
    { pkgs, ... }:
    {
      home.packages = with pkgs; [
        brave
      ];
    };
}
