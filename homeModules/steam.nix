{ ... }:
{
  flake.modules.homeManager.steam =
    { pkgs, lib, ... }:
    let
      toggles = import ./../toggles.nix;
    in
    {
      # Autostart Steam at login. `services.displayManager.autoLogin` is enabled,
      # so this effectively starts Steam right after boot.
      xdg.autostart = {
        enable = true;
        entries = [ "${pkgs.steam}/share/applications/steam.desktop" ];
      };

      # WiVRn's dashboard persists openvr-compat-path (a /nix/store path) in
      # config.json. NixOS/flake updates replace that store path, leaving the
      # saved value dangling and breaking Proton's wineopenxr and xrizer.
      # Drop the override so WiVRn uses the OVR_COMPAT_SEARCH_PATH baked into
      # selectedWivrn, which automatically follows the current pkgs.xrizer.
      # Also keep openvrpaths.vrpath pointing at the current xrizer for
      # Steam/Proton at launch; Wivrn rewrites it at runtime, so it must stay
      # a real file rather than a read-only store symlink.
      home.activation = lib.mkIf toggles.vr.enable {
        wivrnOpenvrCompat = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
          run mkdir -p "$HOME/.config/wivrn" "$HOME/.config/openvr"

          if [ -s "$HOME/.config/wivrn/config.json" ]; then
            run ${pkgs.jq}/bin/jq 'del(."openvr-compat-path")' \
              "$HOME/.config/wivrn/config.json" > "$HOME/.config/wivrn/config.json.tmp"
            run mv "$HOME/.config/wivrn/config.json.tmp" "$HOME/.config/wivrn/config.json"
          fi

          run ${pkgs.jq}/bin/jq -n --arg runtime "${pkgs.xrizer}/lib/xrizer" \
            '{runtime: [$runtime], version: 1}' \
            > "$HOME/.config/openvr/openvrpaths.vrpath.tmp"
          run mv "$HOME/.config/openvr/openvrpaths.vrpath.tmp" "$HOME/.config/openvr/openvrpaths.vrpath"
        '';
      };
    };
}
