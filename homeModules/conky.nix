{ ... }:
{
  flake.modules.homeManager.conky = { pkgs, ... }: {
  services.conky = {
    enable = true;
    # brrr
  };
}
;
}
