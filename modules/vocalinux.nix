{ ... }:
{
  flake.modules.nixos.vocalinux = { ... }:

  {
    # Offline voice dictation (whisper.cpp, VAD-streamed chunks). Package comes
    # from the vocalinux flake input; the module also enables hardware.uinput.
    programs.vocalinux.enable = true;

    # Text injection uses ydotool (see ./ydotool.nix), so no /dev/input access
    # is needed: activation goes through the KDE global shortcut below and the
    # internal evdev hotkey listener is disabled in the seeded config.
    users.users.botmain.extraGroups = [ "input" ];
  };

  # Alt+D toggles dictation. The command talks to the running tray app over
  # D-Bus (`vocalinux --toggle`), so no keyboard device access is required.
  flake.modules.homeManager.vocalinux =
    { pkgs, lib, inputs, ... }:
    let
      voiceSettings = {
        speech_recognition = {
          engine = "whisper_cpp";
          language = "auto";
          # streamed locally by whisper.cpp with VAD segmenting
          whisper_cpp_model_size = "small";
          whisper_cpp_model_variant = "";
          vad_sensitivity = 3;
          silence_timeout = 1.2;
          max_segment_seconds = 90;
        };
        shortcuts = {
          # handled by Plasma, not by the app's evdev listener
          disable_internal_hotkey = true;
          mode = "toggle";
        };
        text_injection = {
          backend = "ydotool";
          auto_capitalize = true;
          append_trailing_space = true;
        };
        sound_effects = {
          enabled = true;
        };
        general = {
          autostart = true;
        };
        ui = {
          start_minimized = true;
          show_overlay = true;
          show_notifications = true;
        };
        history = {
          enabled = true;
          max_items = 10;
          persist = false;
        };
        advanced = {
          # whisper.cpp Vulkan device index (ggml order): 0 = RTX 4080 SUPER,
          # 1 = GTX 1660 SUPER, 2 = AMD iGPU. Keep the dictation model off the
          # primary GPU.
          whispercpp_gpu_device = 1;
        };
      };
      voiceConfigFile = pkgs.writeText "vocalinux-config.json" (builtins.toJSON voiceSettings);
    in
    {
      programs.plasma.hotkeys.commands."vocalinux-toggle" = {
        name = "Dictation (vocalinux)";
        key = "Alt+D";
        command = "${inputs.vocalinux.packages.${pkgs.stdenv.hostPlatform.system}.vocalinux}/bin/vocalinux --toggle";
      };

      # The tray app must be running for `vocalinux --toggle` to answer over
      # D-Bus. The app's own general.autostart flag only writes an autostart
      # entry after its first run, so provide the entry here instead.
      xdg.configFile."autostart/vocalinux.desktop".text = ''
        [Desktop Entry]
        Type=Application
        Name=Vocalinux Dictation
        Comment=Local offline voice dictation
        Exec=${inputs.vocalinux.packages.${pkgs.stdenv.hostPlatform.system}.vocalinux}/bin/vocalinux --start-minimized
        Icon=vocalinux
        Terminal=false
        Categories=Utility;Accessibility;
        StartupNotify=false
        X-GNOME-Autostart-enabled=true
      '';

      # Seed the config when absent; when present, keep the user's settings and
      # only enforce the keys this module depends on. vocalinux rewrites the
      # file on save, so it must stay a real file (not a store symlink).
      home.activation.vocalinuxSeedConfig = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        run mkdir -p "$HOME/.config/vocalinux"
        if [ ! -e "$HOME/.config/vocalinux/config.json" ]; then
          run cp ${voiceConfigFile} "$HOME/.config/vocalinux/config.json"
        else
          run ${pkgs.jq}/bin/jq \
            '.shortcuts.disable_internal_hotkey = true
             | .shortcuts.mode = "toggle"
             | .text_injection.backend = "ydotool"
             | .general.autostart = true
             | .advanced.whispercpp_gpu_device = 1' \
            "$HOME/.config/vocalinux/config.json" > "$HOME/.config/vocalinux/config.json.tmp"
          run mv "$HOME/.config/vocalinux/config.json.tmp" "$HOME/.config/vocalinux/config.json"
        fi
      '';
    };
}
