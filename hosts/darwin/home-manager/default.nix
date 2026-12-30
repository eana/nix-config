{ inputs, ... }:
{
  home-manager.extraSpecialArgs = {
    inherit inputs;
    nixvimInput = inputs.nixvim;
  };
}
