{ ... }:
{
  flake.modules.nixos.vocalinux = { ... }:

{
  # Offline voice dictation (whisper.cpp). Package comes from the vocalinux
  # flake input; the module also enables hardware.uinput.
  programs.vocalinux.enable = true;

  # Wayland needs evdev for the global hotkey, so the user must be able to
  # read /dev/input/event* (ydotool/uinput groups are set in ./ydotool.nix).
  users.users.botmain.extraGroups = [ "input" ];
}
;
}
