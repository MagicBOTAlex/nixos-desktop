# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).

# All overlays given by flakes
flake-overlays:

{
  config,
  stdenv,
  pkgs,
  lib,
  inputs,
  nixpkgs-stable,
  ...
}:

{
  imports = [
    # Include the results of the hardware scan.
    ./hardware-configuration.nix
    ./aliases.nix
    ./docker.nix
    ./modules/drivers/nvidia.nix
    ./modules/drivers/bluetooth.nix
    ./modules/drivers/amdcpu.nix
    ./modules/drivers/silence.nix
    # ./modules/drivers/razor.nix

    # ./modules/crypto/xmr/mining.nix

    ./networking/openvpn-work.nix
    ./networking/anyconnect.nix
    ./networking/networkSetup.nix

    ./overlays.nix

    # ./vms/kube-desk
    # ./vms/opencode-vm
    # ./modules/kubernetes.nix

    # ./modules/audio/receiver-udp.nix
    # ./modules/audio/receiver.nix
    ./modules/audio/notch-therapy.nix

    ./modules/impersonateGitUsers.nix

    ./programs.nix
    ./modules/python.nix
    ./modules/nodejs.nix
    ./modules/steam.nix
    ./modules/spotify.nix
    ./modules/printing3d.nix
    ./modules/customPackages/oscd.nix
    ./modules/flatpak.nix
    ./modules/pigz.nix
    ./modules/clip-push.nix
    ./modules/nrf.nix
    ./modules/brotherPrinter.nix
    # ./modules/blender.nix
    ./modules/ydotool.nix
    ./modules/vocalinux.nix
    ./modules/rust.nix
    ./modules/chinese-keyboard.nix
    # ./modules/ledfx.nix
    ./modules/notify.nix
    ./modules/mineIcons.nix
    ./modules/fonts.nix
    ./modules/kicad.nix
    ./modules/obs.nix
    # ./modules/libreTranslate.nix

    # ./modules/devcam.nix

    ./modules/fishShell.nix
    ./modules/wg-countr.nix
    ./modules/vm-nfs.nix
    ./modules/claude.nix
    # ./modules/strata.nix

    ./modules/mediaNfs.nix
    ./modules/clashVerge.nix
    ./patches/FileZilla

    ./users.nix
    # ./modules/ollama.nix
    # ./modules/meshroom.nix

    ./modules/de.nix

    # ./modules/displayOff.nix

    # Do not disable under here =========================== Disable in toggles.nix
    ./modules/vr.nix
    ./modules/extendedDiscord.nix
    ./modules/bootOptions.nix

  ];

  # # Local AI: Strata serves Qwen4-35B-A3B with a 1M context on port 8080
  # # (OpenAI- and Anthropic-compatible). access = "lan" binds 0.0.0.0 and turns
  # # on an API key; read it with:
  # #   strata launch --show-key --preset "Strata Compact 1M"
  # # Model files live in ~/.local/share/strata (downloaded on first start).
  # services.strata = {
  #   enable = true;
  #   pack = "compact";
  #   context = 1048576;
  #   access = "lan";
  #   presetName = "Strata Compact 1M";
  # };

  # Build aarch64 NixOS systems (Acer Aspire 14 / BOTSnap, ~/Desktop/projects/2026/purwa-nix)
  # here: qemu-user emulation + let botmain run builds with extra-platforms. Added 2026-12-02.
  boot.binfmt.emulatedSystems = [ "aarch64-linux" ];
  boot.binfmt.preferStaticEmulators = true; # static qemu, works inside the build sandbox
  boot.binfmt.registrations.aarch64-linux.preserveArgvZero = true; # "P" flag (gtk3-immodule.cache needs it)

  nix.settings = {
    trusted-users = [
      "root"
      "botmain"
    ];
    # download-attempts = 1;
    # connect-timeout = 1;
    substituters = [
      "https://cache.nixos.org"
      "https://nix-community.cachix.org"
      # "https://cache.deprived.dev"
      "https://cache.nixos-cuda.org"
    ];
    trusted-public-keys = [
      "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
      "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
      # "cache.deprived.dev:B5o97KpSrgbN7OxZCLu0LQYxg+Bj0pB1WiKY5n0HfLY="
      "cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M="
    ];
  };

  nixpkgs.overlays = [
    # Upstream sddm-theme-minesddm still reads `pkgs.system` (deprecated alias).
    # Re-provide it as the real value so the deprecation warning is not emitted.
    (final: prev: { system = final.stdenv.hostPlatform.system; })
    (final: prev: {
      calligra = nixpkgs-stable.legacyPackages.${prev.stdenv.hostPlatform.system}.calligra;
    })
  ]
  ++ flake-overlays;
  environment.systemPackages = with pkgs; [ ];
  nixpkgs.config.allowBroken = true;

  # nix.settings.post-build-hook = pkgs.writeScript "upload-to-cache" ''
  #   #!/bin/sh
  #   set -eu
  #   export IFS=' '
  #   echo "Uploading paths" $OUT_PATHS
  #   exec ${pkgs.nix}/bin/nix copy --to https://cache.deprived.dev $OUT_PATHS
  # '';

  environment.variables.EDITOR = "nvim";

  networking.hostName = "nixos"; # Define your hostname.
  # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.

  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  # Enable networkinrg
  networking.networkmanager.enable = true;

  # Set your time zone.
  time.timeZone = "Europe/Copenhagen";

  # Select internationalisation properties.
  i18n.defaultLocale = "en_DK.UTF-8";

  i18n.extraLocaleSettings = {
    LC_ADDRESS = "da_DK.UTF-8";
    LC_IDENTIFICATION = "da_DK.UTF-8";
    LC_MEASUREMENT = "da_DK.UTF-8";
    LC_MONETARY = "da_DK.UTF-8";
    LC_NAME = "da_DK.UTF-8";
    LC_NUMERIC = "en_US.UTF-8";
    LC_PAPER = "da_DK.UTF-8";
    LC_TELEPHONE = "da_DK.UTF-8";
    LC_TIME = "da_DK.UTF-8";
  };

  # dont worry about it
  nix = {
    channel.enable = false;
    registry = lib.mapAttrs (_: flake: { inherit flake; }) inputs;
    nixPath = lib.mapAttrsToList (n: _: "${n}=flake:${n}") inputs;
    settings = {
      nix-path = lib.mapAttrsToList (n: _: "${n}=flake:${n}") inputs;
      flake-registry = ""; # optional, ensures flakes are truly self-contained
      experimental-features = [
        "nix-command"
        "flakes"
        "pipe-operators"
      ];
    };
  };

  services.openssh = {
    enable = true;
  };

  programs.neovim = {
    enable = true;
    viAlias = true;
    vimAlias = true;
  };

  home-manager = {
    useGlobalPkgs = true;
    extraSpecialArgs = { inherit inputs; };
    users = {
      "botmain" = import ./home.nix;
    };
  };

  # Root uses the exact same module
  home-manager.users.root =
    { pkgs, ... }:
    {
      home.stateVersion = "24.05";
      imports = [ ./modules/nvim.nix ];
    };

  # Configure console keymap
  console.keyMap = "dk-latin1";

  # Enable CUPS to print documents.
  services.printing.enable = true;

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;

  programs.git = {
    enable = true;
    config = {
      user = {
        name = "BOTAlex";
        email = "zhen@deprived.dev";
      };
    };
  };

  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };

  # List services that you want to enable:

  # Enable the OpenSSH daemon.
  # services.openssh.enable = true;

  # Open ports in the firewall.
  # networking.firewall.allowedTCPPorts = [ ... ];
  # networking.firewall.allowedUDPPorts = [ ... ];
  # Or disable the firewall altogether.
  # networking.firewall.enable = false;

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It‘s perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "26.11"; # Read the comment above before changing.

  # --- WiVRn camera passthrough: permissions for the v4l2loopback nodes ---
  # The module itself is configured in modules/obs.nix (video_nr 10-12,
  # card_label, exclusive_caps). v4l2loopback creates its nodes root:root 0600,
  # so grant the video group and put the user in it; otherwise the server
  # (running as the user) cannot open them and camera streaming stays disabled.
  services.udev.extraRules = ''
    KERNEL=="video*", GROUP="video", MODE="0660"
  '';
  users.users.botmain.extraGroups = [ "video" ];
}
