{ ... }:
{
  flake.modules.homeManager.steam = { pkgs, ... }:
{
  # Autostart Steam at login. `services.displayManager.autoLogin` is enabled,
  # so this effectively starts Steam right after boot.
  xdg.autostart = {
    enable = true;
    entries = [ "${pkgs.steam}/share/applications/steam.desktop" ];
  };
}
;
}
