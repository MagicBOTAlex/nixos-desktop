{ ... }:
{
  flake.modules.nixos.razor = { pkgs, ... }:
{
  hardware.openrazer.enable = true;
  hardware.openrazer.users = [ "botmain" ];
}
;
}
