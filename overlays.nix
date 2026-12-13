{ config, pkgs, ... }:
{
  nixpkgs.overlays = [
    (final: prev: {
      zenmonitor = prev.zenmonitor.overrideAttrs (oldAttrs: {
        src = prev.fetchFromGitHub {
          owner = "detiam";
          repo = "zenmonitor3";
          rev = "1e1ceec7353dc418578fe8ae56536bfee6adeca3";
          sha256 = "sha256-q5BeLu0A2XJkJL8ptN4hj/iLhQmpb16QEhOuIhNzVaI=";
        };
      });
    })
    (final: prev: {
      # nixpkgs 2.2.5 node_modules hash does not match the actual output.
      opencode = prev.opencode.overrideAttrs (old: {
        node_modules = old.node_modules.overrideAttrs (_: {
          outputHash = "sha256-prx9dX7kUvs/E3zopkaPk5LXh3xJAy5sZeum/W8L7cA=";
        });
      });
    })
  ];
}
