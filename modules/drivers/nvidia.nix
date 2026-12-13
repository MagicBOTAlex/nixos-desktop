{ ... }:
{
  flake.modules.nixos.nvidia = {
  config,
  pkgs,
  lib,
  ...
}:
{
  nixpkgs.config.nvidia.acceptLicense = true;
  services.xserver.videoDrivers = [ "nvidia" ];
  nixpkgs.config.allowUnfree = true;
  nixpkgs.config.cudaSupport = true;
  nixpkgs.config.cudaVersion = "12.0";

  nixpkgs.overlays = [
    (final: prev: {
    })
  ];

  boot.kernelParams = [
    "nvidia.NVreg_PreserveVideoMemoryAllocations=1"
    "nvidia-drm.modeset=1"
  ];

  # SMB2240W on HDMI-A-2: EDID claims max 75 Hz / 81 kHz / 150 MHz, which makes
  # nvidia-modeset reject 76 Hz. Patched EDID raises the range limits to
  # 77 Hz / 83 kHz / 160 MHz and adds a 1680x1050@75.99 DTD (151 MHz, CVT-RB).
  hardware.display.edid.packages = [
    (pkgs.runCommand "edid-smb2240w-76hz" { } ''
      mkdir -p "$out/lib/firmware/edid"
      base64 -d > "$out/lib/firmware/edid/smb2240w-76hz.bin" <<'EOF'
      AP///////wBMLZkGTzlFTg0UAQOALx54Ku6Vo1RMmSYPVFS/74CBgIFAcU+BAJUAlQ+BDwEBfC6QoGAaHkAwIDYAyygRAAAaAAAA/QA4TR5TEAAKICAgICAgAAAA/ABTTUIyMjQwVwogICAgAAAA/wBITUJaNDAwMDM0CiAgAbcCAQQAAR0AclHQHiBuKFUAyygRAAAeAR0AvFLQHiC4KFVAyygRAAAejArQkCBAMSAMQFUAyygRAAAYjArQiiDgLRAQPpYAyygRAAAY/DqQoGAaHkAwIDYAyygRAAAaAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAuQ==
      EOF
    '')
  ];
  hardware.display.outputs."HDMI-A-2".edid = "smb2240w-76hz.bin";

  hardware.graphics = {
    enable = true;
    enable32Bit = true;
    extraPackages = with pkgs; [ nvidia-vaapi-driver ];
  };

  hardware.nvidia = {
    # package = config.boot.kernelPackages.nvidiaPackages.stable.overrideAttrs
    #   (old:
    #     let
    #       version = "575.57.08";
    #     in
    #     {
    #       src = pkgs.fetchurl {
    #         urls = [ "https://download.nvidia.com/XFree86/Linux-x86_64/${version}/NVIDIA-Linux-x86_64-${version}.run" ];
    #         sha256 = "sha256-KqcB2sGAp7IKbleMzNkB3tjUTlfWBYDwj50o3R//xvI=";
    #       };
    #     });
    # patchelf 0.19.2 produces corrupt ELF headers when --interpreter and
    # --set-rpath are passed in the same invocation (NixOS/nixpkgs#576412),
    # which makes the driver's binaries (nvidia-smi, nvidia-powerd, ...)
    # segfault in ld.so. Re-patch the untouched copies with two separate
    # calls until the fix reaches nixos-unstable; then this can be dropped.
    package = config.boot.kernelPackages.nvidiaPackages.latest.overrideAttrs (old: {
      postFixup = (old.postFixup or "") + ''
        for i in nvidia-cuda-mps-control nvidia-cuda-mps-server nvidia-smi nvidia-debugdump nvidia-powerd; do
          [ -e "$bin/bin/$i" ] || continue
          install -m755 "$bin/origBin/$i" "$bin/bin/$i"
          patchelf --set-rpath "$out/lib:$libPath" "$bin/bin/$i"
          patchelf --set-interpreter "$(cat "$NIX_CC/nix-support/dynamic-linker")" "$bin/bin/$i"
        done
      '';
    });
    open = false;
    nvidiaSettings = true;
    dynamicBoost.enable = false;

    powerManagement = {
      enable = true;
      finegrained = true;
    };

    prime = {
      sync.enable = false;
      intelBusId = "PCI:0:2:0";
      nvidiaBusId = "PCI:1:0:0";

      offload = {
        enable = true;
        enableOffloadCmd = true;
      };
    };
  };

}
;
}
