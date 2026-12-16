# Dendritic pattern: this file is the only entry point.
#
# Every other Nix file in this repository is a flake-parts module (a module of
# the top-level configuration) and is imported automatically — see
# https://github.com/mightyiam/dendritic.
#
# A feature file registers itself, e.g. modules/vr.nix contains
#   flake.modules.nixos.vr = { ... }: { ...system settings... };
# and modules/host.nix assembles those into the actual system.
{
  inputs = {
    # get pinned version of nixpkgs. update with `nix flake update nixpkgs` or `nix flake update` for all inputs
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    nixpkgs-xr.url = "github:nix-community/nixpkgs-xr";
    chaotic.url = "github:chaotic-cx/nyx/nyxpkgs-unstable";
    nix-cachyos-kernel.url = "github:xddxdd/nix-cachyos-kernel";

    # top-level configuration (the dendritic pattern)
    flake-parts.url = "github:hercules-ci/flake-parts";
    import-tree.url = "github:vic/import-tree";

    # home manager
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    plasma-manager = {
      url = "github:nix-community/plasma-manager";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };

    minemouth.url = "github:nikp123/minecraft-plymouth-theme";
    minegrub-world-sel-theme.url = "github:Lxtharia/minegrub-world-sel-theme";
    minesddm = {
      url = "github:Davi-S/sddm-theme-minesddm";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixpkgs-stable.url = "github:NixOS/nixpkgs/nixos-25.11";
    alice-vision-pr.url = "github:NixOS/nixpkgs/pull/256115/head";

    ptyxis.url = "github:MagicBOTAlex/ptyxis-extended";

    android-nixpkgs.url = "github:tadfisher/android-nixpkgs";
    impermanence.url = "github:nix-community/impermanence";

    microvm = {
      url = "github:astro/microvm.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    spicetify-nix.url = "github:Gerg-L/spicetify-nix";

    vocalinux = {
      url = "github:VocaHQ/vocalinux";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    vocalrust = {
      # The GitHub repository is private for now. When it is public again:
      # url = "github:MagicBOTAlex/vocalrust";
      url = "git+file:///home/botmain/vocalrust?ref=main";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    semantra = {
      url = "github:MagicBOTAlex/semantra";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    stickc2-dictation.url = "github:MagicBOTAlex/stickc2-dictation";
  };

  outputs =
    inputs:
    inputs.flake-parts.lib.mkFlake { inherit inputs; } {
      imports = [
        # declares flake.modules.<class> so features can register themselves
        inputs.flake-parts.flakeModules.modules

        # every feature file below is a flake-parts module
        (inputs.import-tree ./modules)
        (inputs.import-tree ./networking)
        (inputs.import-tree ./configs)
        (inputs.import-tree ./homeModules)

        # top-level feature files living outside those directories
        ./aliases.nix
        ./docker.nix
        ./overlays.nix
        ./programs.nix
        ./users.nix
        ./hardware-configuration.nix
        ./configuration.nix
        ./home.nix
        ./patches/FileZilla
      ];
    };
}
