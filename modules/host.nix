# Assembly layer: declares the concrete host and which features it is made of.
# Feature modules are registered as `flake.modules.nixos.<name>` in the files
# next to this one (and in networking/, configs/, homeModules/).
{
  self,
  inputs,
  ...
}:
{
  flake.nixosConfigurations.nixos = inputs.nixpkgs.lib.nixosSystem {
    specialArgs = {
      inherit inputs self;
    };

    modules = [
      { nixpkgs.hostPlatform = "x86_64-linux"; }

      # base system
      self.modules.nixos.configuration
      self.modules.nixos.hardware-configuration
      self.modules.nixos.aliases
      self.modules.nixos.docker
      self.modules.nixos.high-kube
      self.modules.nixos.high-kube-longhorn
      self.modules.nixos.overlays
      self.modules.nixos.programs
      self.modules.nixos.users

      # hardware / drivers
      self.modules.nixos.nvidia
      self.modules.nixos.bluetooth
      self.modules.nixos.amdcpu
      self.modules.nixos.silence

      # networking
      self.modules.nixos.openvpn-work
      self.modules.nixos.anyconnect
      self.modules.nixos.networkSetup

      # desktop and applications
      self.modules.nixos.de
      self.modules.nixos.python
      self.modules.nixos.nodejs
      self.modules.nixos.steam
      self.modules.nixos.spotify
      self.modules.nixos.printing3d
      self.modules.nixos.oscd
      self.modules.nixos.flatpak
      self.modules.nixos.pigz
      self.modules.nixos.clip-push
      self.modules.nixos.nrf
      self.modules.nixos.brotherPrinter
      self.modules.nixos.ydotool
      self.modules.nixos.vocalinux
      self.modules.nixos.stickc2-dictation
      self.modules.nixos.rust
      self.modules.nixos.chinese-keyboard
      self.modules.nixos.notify
      self.modules.nixos.mineIcons
      self.modules.nixos.fonts
      self.modules.nixos.kicad
      self.modules.nixos.obs
      self.modules.nixos.fishShell
      self.modules.nixos.wg-countr
      self.modules.nixos.vm-nfs
      self.modules.nixos.claude
      self.modules.nixos.mediaNfs
      self.modules.nixos.clashVerge
      self.modules.nixos.FileZilla

      # audio / input helpers
      self.modules.nixos.notch-therapy
      self.modules.nixos.spotify-idle-close

      # do not disable under here ============== disable in toggles.nix
      self.modules.nixos.vr
      self.modules.nixos.extendedDiscord
      self.modules.nixos.bootOptions

      # flake-provided NixOS modules
      inputs.spicetify-nix.nixosModules.default
      inputs.impermanence.nixosModules.impermanence
      inputs.stickc2-dictation.nixosModules.default
      inputs.home-manager.nixosModules.default
      inputs.microvm.nixosModules.host
      inputs.chaotic.nixosModules.default
      {
        home-manager.sharedModules = [ inputs.plasma-manager.homeModules.plasma-manager ];
      }
      inputs.minesddm.nixosModules.default
      inputs.minegrub-world-sel-theme.nixosModules.default
      inputs.nix-index-database.nixosModules.nix-index
      inputs.nixpkgs-xr.nixosModules.nixpkgs-xr
      inputs.vocalinux.nixosModules.vocalinux
      { programs.nix-index-database.comma.enable = true; }
    ];
  };
}
