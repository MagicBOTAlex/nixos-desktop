{
  vr.enable = true; # baller
  vscode.enable = true;
  ptyxis.enable = true;

  chinese-keyboard.enable = true;

  discord = {
    limit = false;
    extended = false;
    allowedTime = 180;
  };

  blender.version = "5.0.0";

  kernel.useCachyOS = false;
  kernel.ccache = false; # true = compile linux_latest locally with ccache (slow, non-substitutable)
  boot = {
    mineboot.enable = true;
  };
}
