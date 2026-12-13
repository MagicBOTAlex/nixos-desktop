{ ... }:
{
  flake.modules.nixos.obs = { config, pkgs, ... }:

{
  environment.systemPackages = [ pkgs.obs-studio ];

  # Build and expose the out-of-tree kernel module.
  # Kernel >= 7.3 runs depmod during modules_install, which writes modules.*
  # metadata into $out. That conflicts with the kernel's own modules tree when
  # NixOS builds the combined modules environment, so drop the generated
  # metadata and let NixOS regenerate it.
  boot.extraModulePackages = [
    (config.boot.kernelPackages.v4l2loopback.overrideAttrs (old: {
      postInstall = (old.postInstall or "") + ''
        rm -f $out/lib/modules/*/modules.*
      '';
    }))
  ];

  # Optional: Automatically load the module at boot
  boot.kernelModules = [ "v4l2loopback" ];

  # Set module parameters declaratively.
  # video_nr 10-12 are the WiVRn camera passthrough devices (see
  # Desktop/projects/2026/questHack); device 0 stays available for OBS.
  # exclusive_caps is a per-device array, so it must be set for every slot
  # (index 0..2 = video10..12); a single value only applies to the first device,
  # which leaves the other cameras unable to be opened by readers.
  boot.extraModprobeConfig = ''
    options v4l2loopback exclusive_caps=1,1,1,1,1,1,1,1 video_nr=10,11,12 card_label="WiVRn camera 0,WiVRn camera 1,WiVRn camera 2"
  '';
}
;
}
