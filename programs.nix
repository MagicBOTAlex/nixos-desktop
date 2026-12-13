{ pkgs, inputs, ... }:
{
  environment.systemPackages = with pkgs; [
    neovim
    wget
    iproute2
    curl
    fastfetch
    tree
    ncdu
    screen
    nixfmt-tree
    ffmpeg
    bitwarden-desktop
    slack

    ### Desktop programs
    wl-clipboard
    killall
    # fontforge
    gparted
    prismlauncher
    openjdk25 # newer JVM for GTNH (better GC, lower memory than 17)
    mission-center
    ungoogled-chromium
    megasync
    # dotnet-sdk_8
    nuget-to-json
    vlc
    filezilla
    arduino-ide
    # krita
    jq
    sublime-merge
    python313Packages.fonttools
    kiwix
    # rustdesk
    # (pkgs.callPackage ./modules/customPackages/rustdesk/rustdesk.nix { })
    (pkgs.callPackage ./modules/customPackages/shreddit/shreddit.nix { })
    (pkgs.callPackage ./modules/customPackages/rexit { })
    (pkgs.callPackage ./modules/customPackages/learnharness { })
    borgbackup
    pinta
    kdePackages.kdenlive
    qemu
    wireguard-tools
    tesseract
    gcc
    signal-desktop
    kubectl
    pulseaudioFull
    kdiskmark
    ibus
    osc

    inkscape
    immich-cli
    drawio
    sg3_utils
    opencode
    # linuxKernel.packages.linux_6_12.turbostat
    unityhub
    cheese
    legendary-gl # Epic games
    yt-dlp
    pigz
    heroic
    unzip
    argocd

    wineWow64Packages.waylandFull
    # winetricks
    vulkan-loader
    vulkan-validation-layers
    (pkgs.wine.override { wineBuild = "wine64"; })
    conky
    gitoxide
    codex
    herdr-desktop

    inputs.semantra.packages.${pkgs.stdenv.hostPlatform.system}.semantra # local semantic search

    libreoffice-stable
    hunspell
    hunspellDicts.da-dk
    appimage-run
    go
    bruno

    kdePackages.kio
    kdePackages.kio-extras
    kdePackages.breeze-icons
    kdePackages.dolphin-plugins
    kdePackages.kdesdk-thumbnailers # new
    kdePackages.kdegraphics-thumbnailers # new
    kdePackages.kdegraphics-mobipocket # new
    kdePackages.kimageformats # new
    kdePackages.qtimageformats # new
    kdePackages.ffmpegthumbs # new
    kdePackages.taglib # new
    resvg # new
    kdePackages.dolphin
    qt6.qtimageformats
    busybox
    libqalculate
    coppwr
    mqtt-explorer
    ledfx
    headsetcontrol
    openscad
    unrar
    platformio

    efibootmgr
    brave
    rpi-imager
    grub2
    nvitop
  ];

  programs.noisetorch.enable = true;
  programs.starship.enable = true;
  nixpkgs.config.permittedInsecurePackages = [
    "libxml2-2.13.8" # For unityhub
    "libsoup-2.74.3" # Unityhub
    "segger-jlink-qt4-874"
    "qtwebengine-5.15.19"
    "segger-jlink-qt4-952"
    "segger-jlink-qt4-970"
  ];

  programs.nix-ld.enable = true;
  programs.nix-ld.libraries = with pkgs; [
    libgbm
    libX11
    libglvnd
    vulkan-loader
  ];
}
