{ ... }:
{
  flake.modules.nixos.stickc2-dictation = { ... }: {
    services.stickc2-dictation.enable = true;
  };
}
