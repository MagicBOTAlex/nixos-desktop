{ ... }:
{
  flake.modules.nixos.bootOptions = {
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

      # linux_latest from cache.nixos.org (substitutable). A locally compiled
      # kernel is available via toggles.kernel.ccache for kernel hacking.
      boot.kernelPackages = pkgs.linuxPackages_latest;

      # opt-in: build linux_latest locally through ccache (cache in /var/cache/ccache).
      # Note this makes the kernel non-substitutable, so every version bump means
      # a full local build; keep the toggle off unless iterating on kernel code.
      programs.ccache.enable = true;
      nix.settings.extra-sandbox-paths = lib.mkIf (toggles.kernel.ccache or false) [ "/var/cache/ccache" ];

    }

    # CachyOS kernel
    (lib.mkIf (toggles.kernel.useCachyOS) {
      boot.kernelPackages = pkgs.linuxPackages_cachyos-lto;
    })

    # Locally compiled linux_latest through ccache (non-substitutable!)
    (lib.mkIf (toggles.kernel.ccache or false) {
      boot.kernelPackages = pkgs.linuxPackagesFor (pkgs.linux_latest.override {
        # programs.ccache only configures packageNames; set the cache explicitly
        # so the wrapper doesn't fall back to $HOME (unwritable in the sandbox).
        stdenv = pkgs.ccacheStdenv.override {
          extraConfig = ''
            export CCACHE_COMPRESS=1
            export CCACHE_DIR=/var/cache/ccache
            export CCACHE_UMASK=007
            export CCACHE_SLOPPINESS=random_seed,time_macros,include_file_mtime,include_file_ctime
            if [ ! -d "$CCACHE_DIR" ] || [ ! -w "$CCACHE_DIR" ]; then
              echo "ccache: $CCACHE_DIR missing or not writable (not in the sandbox?)" >&2
              exit 1
            fi
          '';
        };
      });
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
;
}
