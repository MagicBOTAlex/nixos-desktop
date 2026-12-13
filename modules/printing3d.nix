{ ... }:
{
  flake.modules.nixos.printing3d = {
  lib,
  pkgs,
  fetchurl,
  ...
}:
let
  orcaLogo = pkgs.fetchurl {
    url = "https://raw.githubusercontent.com/SoftFever/OrcaSlicer/main/resources/images/OrcaSlicer.png";
    sha256 = "02438fvggqsglxgpc4pvyjdr0la51j0ak99g8lz7b3a8hqdg3wpw";
  };
  orcaPkg = pkgs.orca-slicer;
  # (pkgs.callPackage ./customPackages/orcaslicer/orcaslicer.nix { });
  orcaSlicerDesktopItem = pkgs.makeDesktopItem {
    name = "orca-slicer-dri";
    desktopName = "OrcaSlicer (DRI)";
    genericName = "3D Printing Software";
    icon = orcaLogo;
    exec = "env __GLX_VENDOR_LIBRARY_NAME=mesa __EGL_VENDOR_LIBRARY_FILENAMES=/run/opengl-driver/share/glvnd/egl_vendor.d/50_mesa.json MESA_LOADER_DRIVER_OVERRIDE=zink GALLIUM_DRIVER=zink WEBKIT_DISABLE_DMABUF_RENDERER=1  ${orcaPkg}/bin/orca-slicer %U";
    terminal = false;
    type = "Application";
    mimeTypes = [
      "model/stl"
      "model/3mf"
      "application/vnd.ms-3mfdocument"
      "application/prs.wavefront-obj"
      "application/x-amf"
      "x-scheme-handler/orcaslicer"
    ];
    categories = [
      "Graphics"
      "3DGraphics"
      "Engineering"
    ];
    keywords = [
      "3D"
      "Printing"
      "Slicer"
      "slice"
      "3D"
      "printer"
      "convert"
      "gcode"
      "stl"
      "obj"
      "amf"
      "SLA"
    ];
    startupNotify = false;
    startupWMClass = "orca-slicer";
  };

  mimeappsListContent = ''
    [Default Applications]
    model/stl=orca-slicer-dri.desktop;
    model/3mf=orca-slicer-dri.desktop;
    application/vnd.ms-3mfdocument=orca-slicer-dri.desktop;
    application/prs.wavefront-obj=orca-slicer-dri.desktop;
    application/x-amf=orca-slicer-dri.desktop;

    [Added Associations]
    model/stl=orca-slicer-dri.desktop;
    model/3mf=orca-slicer-dri.desktop;
    application/vnd.ms-3mfdocument=orca-slicer-dri.desktop;
    application/prs.wavefront-obj=orca-slicer-dri.desktop;
    application/x-amf=orca-slicer-dri.desktop;
  '';

  orcaSlicerMimeappsList = pkgs.writeText "orca-slicer-mimeapps.list" mimeappsListContent;

  # freecad-nightly = pkgs.freecad.overrideAttrs
  #   (fina: prev: {
  #
  #     patches = [ ];
  #     version = "9e7b5f6";
  #     src = pkgs.fetchFromGitHub {
  #       owner = "FreeCAD";
  #       repo = "FreeCAD";
  #       rev = "9e7b5f6";
  #       hash = "sha256-fkdRbIT6pITetwHK54t2dWAAVtxOzJH0z+EVlcPc3iQ=";
  #     };
  #   });

  orca-slicer-gitfix = pkgs.symlinkJoin {
    name = "orca-slicer";
    paths = [ pkgs.orca-slicer ];
    buildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      wrapProgram $out/bin/orca-slicer \
        --prefix LC_ALL : C \
        --prefix MESA_LOADER_DRIVER_OVERRIDE : zink \
        --prefix WEBKIT_DISABLE_DMABUF_RENDERER : 1 \
        --prefix __EGL_VENDOR_LIBRARY_FILENAMES : ${pkgs.mesa}/share/glvnd/egl_vendor.d/50_mesa.json \
        --prefix GALLIUM_DRIVER : zink
    '';
  };

  freecadAppImageSrc = pkgs.fetchurl {
    url = "https://github.com/FreeCAD/FreeCAD/releases/download/1.1rc2/FreeCAD_1.1rc2-Linux-x86_64-py311.AppImage";
    sha256 = "sha256-xyYgbpnvcofS/zp+wDa3q87KLrBAq/PXjelGl4mHYww=";
  };

  freecadAppImage = pkgs.stdenvNoCC.mkDerivation {
    pname = "freecad-weekly-appimage";
    version = "2025.11.05";
    src = freecadAppImageSrc;
    dontUnpack = true;

    installPhase = ''
      mkdir -p $out/opt/freecad-weekly
      cp "$src" "$out/opt/freecad-weekly/FreeCAD_weekly-2025.11.05-Linux-x86_64-py311.AppImage"
      chmod +x "$out/opt/freecad-weekly/FreeCAD_weekly-2025.11.05-Linux-x86_64-py311.AppImage"
    '';
  };

  craftingTable = pkgs.fetchurl {
    name = "CraftingTable.png";
    url = "https://deprived.dev/assets/zhen/nixos/CraftingTable.png";
    hash = "sha256-7665bl6HOBBp32ixgiS10wMBR3xBjNv6JK/Lmag0BwU=";
  };

  freecadWrapper = pkgs.writeShellScriptBin "freecad-weekly" ''
    exec ${pkgs.appimage-run}/bin/appimage-run \
      ${freecadAppImage}/opt/freecad-weekly/FreeCAD_weekly-2025.11.05-Linux-x86_64-py311.AppImage "$@"
  '';

  freecadDesktop = pkgs.makeDesktopItem {
    name = "freecad-weekly";
    desktopName = "FreeCAD";
    comment = "FreeCAD 1.1 weekly preview (2025-11-05)";
    exec = "${freecadWrapper}/bin/freecad-weekly";
    icon = "${craftingTable}";
    categories = [
      "Graphics"
      "3DGraphics"
      "Engineering"
    ];
    terminal = false;
  };

  harmonyos-sans-sc = pkgs.stdenvNoCC.mkDerivation {
    pname = "harmonyos-sans-sc";
    version = "unstable-2023-07-28";

    src = pkgs.fetchFromGitHub {
      owner = "ajacocks";
      repo = "harmonyos-sans-font";
      # Target commit that contains the font files
      rev = "33172a5f6b9122f2310a6a26c64f7f64e38a8456";
      hash = "sha256-b29XpkGkwIp+LjBOSQfv/gUCKm6nKSv/rJ1GYwI4PdA=";
    };

    installPhase = ''
      runHook preInstall

      install -d -m 0755 "$out/share/fonts/truetype"

      # Match and install only SC Regular and Bold TTF files across repo subdirectories
      find . -type f \( \
        -name "*HarmonyOS_Sans_SC_Regular.ttf" -o \
        -name "*HarmonyOS_Sans_SC_Bold.ttf" \
      \) -exec install -m 0644 -t "$out/share/fonts/truetype" {} +

      runHook postInstall
    '';

    meta = with lib; {
      description = "HarmonyOS Sans SC (Regular and Bold)";
      license = licenses.unfree;
      platforms = platforms.all;
    };
  };
in
{
  fonts = {
    fontDir.enable = true;

    packages = with pkgs; [
      # Custom derivation (HarmonyOS Sans SC Regular & Bold)
      harmonyos-sans-sc
      noto-fonts
      dejavu_fonts
      liberation_ttf

      # Official nixpkgs: NanumGothic (Regular, Bold, ExtraBold)
      nanum

      google-fonts
    ];
  };

  environment.systemPackages = with pkgs; [
    # pkgs.freecad
    # (pkgs.callPackage ./customPackages/freecad/freecad.nix { })
    # (pkgs.callPackage ./customPackages/orcaslicer/orcaslicer.nix { })
    # pkgs.orca-slicer
    orcaSlicerDesktopItem
    orcaPkg
    # bambu-studio
    # orca-slicer-gitfix
    # freecadAppImage
    # freecadWrapper
    freecadDesktop
    nanum
    nanum-gothic-coding
    (pkgs.writeTextDir "share/mime/packages/freecad.xml" ''
      <?xml version="1.0" encoding="UTF-8"?>
      <mime-info xmlns="http://www.freedesktop.org/standards/shared-mime-info">
        <mime-type type="application/x-freecad">
          <comment>FreeCAD Document</comment>
          <glob pattern="*.FCStd" priority="100"/>
          <sub-class-of type="application/zip"/>
        </mime-type>
      </mime-info>
    '')
  ];

  xdg.mime = {
    enable = true;
    defaultApplications = {
      "application/x-freecad" = [ "org.freecad.FreeCAD.desktop" ];
    };
  };

  nixpkgs.overlays = [
    (final: prev: {
      bambu-studio = prev.bambu-studio.overrideAttrs (oldAttrs: {
        nativeBuildInputs = (oldAttrs.nativeBuildInputs or [ ]) ++ [
          final.cudaPackages.cuda_nvcc
        ];
        buildInputs = (oldAttrs.buildInputs or [ ]) ++ [
          final.cudaPackages.cuda_cudart
        ];
      });
    })
  ];

  # environment.variables = { QT_QPA_PLATFORM = "xcb"; };

  # nixpkgs.config.permittedInsecurePackages = [ "libsoup-2.74.3" ];
  # environment.etc."xdg/mimeapps.list".source = orcaSlicerMimeappsList;
  # environment.etc."xdg/mimeapps.list".mode = "0644";
}
;
}
