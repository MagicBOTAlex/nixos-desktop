{ ... }:
{
  flake.modules.nixos.pigz = { pkgs, ... }: {
  # environment.variables.GZIP = "pigz";
  environment.systemPackages = with pkgs; [ pigz ];
}
;
}
