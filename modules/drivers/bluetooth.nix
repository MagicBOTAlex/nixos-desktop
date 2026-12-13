{ ... }:
{
  flake.modules.nixos.bluetooth = { pkgs, ... }: {
  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
    settings = {
      General = {
        Experimental = true; # Show battery charge of Bluetooth devices
        FastConnectable = true;
      };
      Policy = { AutoEnable = true; };
    };
  };
}
;
}
