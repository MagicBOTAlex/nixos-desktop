{ ... }:
{
  flake.modules.nixos.nrf = { pkgs, lib, ... }: {
    nixpkgs.config.allowUnfree = true;

    # The J-Link pack is only downloadable from segger.com via a POST that
    # refuses to resume, so fetchurl fails ("curl: (43) HTTP upload cannot be
    # resumed"). The pack (sha256-oYDvdsSIw/rlM/foZRUuD/0TzvONOtQL5fr3XmJkowI=,
    # JLink 970) is seeded into the store instead:
    #   curl -L --data accept_license_agreement=accepted \
    #     -o /tmp/JLink_Linux_V970_x86_64.tgz \
    #     https://www.segger.com/downloads/jlink/JLink_Linux_V970_x86_64.tgz
    #   nix store add-file --name JLink_Linux_V970_x86_64.tgz /tmp/JLink_...tgz
    # nrfconnect's FHS env uses segger-jlink-headless, which shares this src.
    nixpkgs.config.segger-jlink.acceptLicense = true;
    environment.systemPackages = with pkgs; [ nrfconnect nrfutil nrf-udev segger-jlink ];
  };
}
