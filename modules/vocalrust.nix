{ ... }:
{
  # Voice dictation (Rust rewrite of Vocalinux). It also answers to Vocalinux's
  # D-Bus name, which the StickC2 bridge calls.
  flake.modules.nixos.vocalrust = { ... }: {
    programs.vocalrust.enable = true;
    programs.vocalrust.users = [ "botmain" ];
  };

  # Settings live in ~/.config/vocalrust/config.json and are edited in the app.
  flake.modules.homeManager.vocalrust =
    { lib, ... }:
    {
      # Keeps its old id: a second entry for Alt+D would clash with the one
      # that Plasma remembers.
      programs.plasma.hotkeys.commands."vocalinux-toggle" = {
        name = "Dictation (vocalrust)";
        key = "Alt+D";
        command = "/run/current-system/sw/bin/vocalrust --toggle";
      };

      xdg.configFile."autostart/vocalrust.desktop".text = ''
        [Desktop Entry]
        Type=Application
        Name=vocalrust
        Comment=Voice dictation
        Exec=/run/current-system/sw/bin/vocalrust --start-minimized
        Icon=vocalrust
        Terminal=false
        StartupNotify=false
      '';
    };
}
