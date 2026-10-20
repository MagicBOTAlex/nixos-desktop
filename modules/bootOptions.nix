{
  config,
  lib,
  pkgs,
  inputs,
  ...
}:
let
  toggles = import ./../toggles.nix;
in
{
  config = lib.mkMerge [
    {
      systemd.services."force-ntsync" = {
        enable = true;
        description = "Modprobe ntsync";
        before = [ "flannel.service" ];
        wantedBy = [
          "multi-user.target"
          "flannel.service"
        ];

        script = ''
          ${pkgs.kmod}/bin/modprobe ntsync
        '';
      };

      hardware.enableRedistributableFirmware = true;
      boot.initrd.kernelModules = [ "amdgpu" ];
      # Silent, seamless handoff from GRUB/Plymouth to userspace.
      # consoleLogLevel = 0 hides kernel messages (incl. the harmless Zen5
      # "RDSEED32 is broken" erratum workaround) during the initrd phase.
      boot.consoleLogLevel = 0;
      boot.initrd.verbose = false;
      boot.kernelParams = [
        "quiet"
        "splash"
        "usbcore.autosuspend=120"
        "nr_hugepages=4096"
        "ntsync"
      ];
      # boot.consoleLogLevel = 0;
      boot.loader.timeout = 0; # boot immediately, no selection screen
      boot.loader.grub = {
        enable = true;
        efiSupport = true;
        devices = [ "nodev" ]; # UEFI: don’t write to a disk MBR
        default = "0";
        useOSProber = true;
        timeoutStyle = "hidden"; # no GRUB menu drawn
        configurationLimit = 10; # fewer entries = faster grub.cfg parsing
      };
      boot.loader.efi.canTouchEfiVariables = true;
      boot.loader.efi.efiSysMountPoint = "/boot";

      boot.kernelPackages = pkgs.linuxPackages_latest;

    }

    # CachyOS kernel
    (lib.mkIf (toggles.kernel.useCachyOS) {
      boot.kernelPackages = pkgs.linuxPackages_cachyos-lto;
    })

    (lib.mkIf (toggles.boot.mineboot.enable or false) {
      boot.plymouth = {
        enable = true;
        theme = "mc";
        themePackages = [
          inputs.minemouth.packages.${pkgs.stdenv.hostPlatform.system}.plymouth-minecraft-theme
        ];
      };

      boot.loader.grub = {
        minegrub-world-sel = {
          enable = true;
          customIcons = [
            {
              name = "nixos";
              lineTop = "NixOS W";
              lineBottom = "Survival Mode, No Cheats, Version: 23.11";
              imgName = "nixos";
              # customImg = builtins.path {
              #   path = ./nixos-logo.png;
              #   name = "nixos-img";
              # };
            }
          ];
        };
      };

      services.displayManager.sddm.settings.Theme.Current = "minesddm";
    })
  ];
}
