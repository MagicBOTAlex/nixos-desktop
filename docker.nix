{ ... }:
{
  flake.modules.nixos.docker = {pkgs, ...} : {
  virtualisation.docker.enable = true;

  hardware.nvidia-container-toolkit.enable = true;
}
;
}
