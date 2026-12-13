{ ... }:
{
  flake.modules.nixos.vr = {
  config,
  lib,
  pkgs,
  inputs,
  ...
}:
let
  oscavmgrSrc = pkgs.fetchFromGitHub {
    owner = "MagicBOTAlex";
    repo = "oscavmgr";
    rev = "ca33eb0";
    hash = "sha256-R5ECgP4hZUnOSdKWsXiHChmDJ74CjDVhRxI7+ZUctHA=";
  };

  modded-oscavmgr = pkgs.oscavmgr.overrideAttrs (old: {
    src = oscavmgrSrc;
    cargoDeps = pkgs.rustPlatform.fetchCargoVendor {
      src = oscavmgrSrc;
      hash = "sha256-R8UzXy44fli54zHEIZ+MdpHEggvoD06YXm5gpfMNfK0=";
    };
    cargoHash = "sha256-R8UzXy44fli54zHEIZ+MdpHEggvoD06YXm5gpfMNfK0=";

    # The newer cargo vendor layout nests git sources under source-git-*.
    postPatch = ''
      alvr_session=$(find "$cargoDepsCopy" -type f -path '*/alvr_session-*/build.rs' | head -n1)
      substituteInPlace "$alvr_session" \
        --replace-fail \
          'alvr_filesystem::workspace_dir().join("openvr/headers/openvr_driver.h")' \
          '"${pkgs.openvr}/include/openvr/openvr_driver.h"'
    '';
  });

  steamUser = "botmain"; # Target linux user
  vrPath = "/home/${steamUser}/.local/share/Steam/steamapps/common/SteamVR/bin/linux64/vrcompositor-launcher";

  # WiVRn from the fork: camera passthrough on top of upstream master, plus the
  # NixOS patch (NVENC enabled, driver rpath) that makes the packaged server
  # work on this NVIDIA host. No streaming-path or performance changes.
  # Pinned to the v0.3.0-cameras tag; bump rev/hash to update.
  wivrnForkSrc = pkgs.fetchFromGitHub {
    owner = "MagicBOTAlex";
    repo = "WiVRn";
    rev = "56bc6e45e9cdb4e8fc2ff7c51c3a132e6b3ed077";
    hash = "sha256-LtiwAIr54cIBd2nLtSnYFjqyTMeZk6pEzehau+0bPTs=";
  };

  selectedWivrn = (pkgs.wivrn.override { cudaSupport = true; }).overrideAttrs (oldAttrs: {
    version = "0.3.2-cameras";
    src = wivrnForkSrc;

    # NVENC dlopen()s libcuda/libnvidia-encode at runtime and NixOS does not put
    # the driver libraries on the default search path. The addDriverRunpath hook
    # does not reach these binaries, so patch the real binaries (the plain
    # wivrn-server is a launcher) and the monado libraries. Without this the
    # server starts and then reports "nvenc not supported" for every codec.
    postFixup = (oldAttrs.postFixup or "") + ''
      for f in $out/bin/.wivrn-server-wrapped $out/bin/.wivrn-dashboard-wrapped $out/lib/wivrn/*.so*; do
        if [ -f "$f" ]; then
          patchelf --add-rpath /run/opengl-driver/lib "$f" || true
        fi
      done
    '';
  });

  randomLibs = with pkgs; [
    alsa-lib
    atk
    cairo
    dbus
    fontconfig
    gdk-pixbuf
    glib
    gtk3
    libGL
    libclang
    libxkbcommon
    openssl
    openvr
    openxr-loader
    pango
    pipewire
    wayland
    libX11
    libXext
    libXrandr
    libxcb
  ];

  selectedWlx = pkgs.wayvr;

  # selectedWlx = pkgs.wlx-overlay-s.overrideAttrs (final: old: {
  #   buildInputs = randomLibs;
  #   src = pkgs.fetchFromGitHub {
  #     owner = "MagicBOTAlex";
  #     repo = "wlx-overlay-s";
  #     rev = "main";
  #     hash = "sha256-RCJWi5NGyS7wWb3XDrG8XRNizuiitRc06eksxfLvyws=";
  #   };
  #
  #   postPatch = ''
  # '';

  # });
  # selectedWlx = pkgs.wlx-overlay-s.overrideAttrs (final: old: {
  #   buildInputs = randomLibs;
  #   src = pkgs.fetchFromGitHub {
  #     owner = "galister";
  #     repo = "wlx-overlay-s";
  #     rev = "next";
  #     hash = "sha256-qPS20ijPG6Qa1g6iZOgC/gRwtzsvkPyAFLbIaGn/nIU=";
  #   };
  #
  #   cargoDeps = pkgs.rustPlatform.fetchCargoVendor {
  #     inherit (final) src patches;
  #     inherit (old.cargoDeps) name;
  #     hash = "sha256-ISKsYwIC1R4nMzakStKrCEtOxJfne8H6TCQLpNG6owE=";
  #   };
  #
  #   postPatch = ''
  # '';
  #   postInstall = ''
  #   '';
  #   desktopItems = [
  #     (pkgs.makeDesktopItem {
  #       name = "wlx-overlay-s";
  #       desktopName = "WlxOverlay-S";
  #       exec = "wlx-overlay-s";
  #       icon = "wlx-overlay-s";
  #       terminal = true;
  #       categories = [
  #         "Utility"
  #         "X-WiVRn-VR"
  #       ];
  #     })
  #   ];
  #
  # });

in
{
  networking.firewall.allowedUDPPorts = [
    5353
    9757
  ];
  networking.firewall.allowedTCPPorts = [
    5353
    9757
  ];

  environment.systemPackages =
    with pkgs;
    [
      motoc # Quest to PC tracking calibration
      # Requires "--fallback" in sudo nixos-rebuild switch --flake /etc/nixos --impure  --fallback
      selectedWlx
      # (pkgs.callPackage ./submodules/vrcft.nix { })
      modded-oscavmgr
      # oscavmgr
      vrcadvert
      # inputs.avalonia.packages.x86_64-linux.default
      eepyxr
      bs-manager
      openvr
      slimevr
      selectedWivrn
      android-tools
    ]
    ++ randomLibs;

  # systemd.user.services.wayvr = {
  #   description = "wayvr";
  #
  #   # Start in the user session
  #   wantedBy = [ "default.target" ];
  #
  #   # Unlimited restarts
  #   startLimitIntervalSec = 0;
  #   startLimitBurst = 0;
  #
  #   serviceConfig = {
  #     ExecStart = "${pkgs.wayvr}/bin/wayvr";
  #     Restart = "always";
  #     RestartSec = 1;
  #   };
  # };

  # services.wivrn = {
  #   enable = true;
  #   openFirewall = true;
  #   highPriority = true;
  #   autoStart = true;
  #   # package = (pkgs.callPackage ./customPackages/wivrn/wivrn.nix { }).overrideAttrs (oldAttrs: {
  #   package = selectedWivrn;
  #
  #   # defaultRuntime = true;
  # };

  nixpkgs.config.cudaSupport = true;

  # services.udev.extraRules = ''
  #   # SlimeVR Dongle (1209:7690)
  #   SUBSYSTEM=="tty", ATTRS{idVendor}=="1209", ATTRS{idProduct}=="7690", MODE="0666"
  #   KERNEL=="hidraw*", ATTRS{idVendor}=="1209", ATTRS{idProduct}=="7690", MODE="0666"
  #
  #   # SlimeVR Tracker via USB (1209:7692) - Needed for wired connection/debugging
  #   SUBSYSTEM=="tty", ATTRS{idVendor}=="1209", ATTRS{idProduct}=="7692", MODE="0666"
  #   KERNEL=="hidraw*", ATTRS{idVendor}=="1209", ATTRS{idProduct}=="7692", MODE="0666"
  # '';

  services.udev.packages = [ pkgs.slimevr ];

  # # Root oneshot that grants CAP_SYS_NICE to vrcompositor-launcher
  # systemd.services.steamvr-cap-sys-nice = {
  #   description = "Grant CAP_SYS_NICE to SteamVR vrcompositor-launcher";
  #   after = [ "local-fs.target" ];
  #   serviceConfig = {
  #     Type = "oneshot";
  #     ExecStart = "${pkgs.libcap}/bin/setcap CAP_SYS_NICE+eip ${vrPath}";
  #   };
  #   wantedBy = [ "multi-user.target" ];
  # };
  #
  # # Re-run the service whenever the binary appears/changes
  # systemd.paths.steamvr-cap-sys-nice = {
  #   wantedBy = [ "multi-user.target" ];
  #   pathConfig = {
  #     PathExists = vrPath;
  #     PathChanged = vrPath;
  #   };
  # };
}
;
}
