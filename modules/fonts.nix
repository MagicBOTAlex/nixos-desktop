{ ... }:
{
  flake.modules.nixos.fonts = { pkgs, ... }:
{
  fonts.packages = with pkgs; [
    nerd-fonts.fira-code
    nerd-fonts.droid-sans-mono
  ];
}
;
}
