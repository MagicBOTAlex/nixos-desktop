{ ... }:
{
  flake.modules.nixos.anyconnect = # Cisco AnyConnect-compatible VPN via OpenConnect.
#
# The official Cisco Secure Client is proprietary and not packaged for NixOS.
# OpenConnect speaks the AnyConnect protocol and integrates with NetworkManager,
# so connections can be created from the KDE network applet or with nmcli.
{ pkgs, ... }:
{
  # VPN backend for NetworkManager (adds "Cisco AnyConnect compatible VPN").
  networking.networkmanager.plugins = [ pkgs.networkmanager-openconnect ];

  environment.systemPackages = with pkgs; [
    openconnect # CLI client: openconnect vpn.example.com
    vpn-slice # optional split-tunneling helper for the CLI client
  ];
}
;
}
