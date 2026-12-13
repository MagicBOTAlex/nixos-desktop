{ ... }:
{
  flake.modules.nixos.claude = { pkgs, lib, ... }:

{
  nixpkgs.config.allowUnfreePredicate =
    pkg: builtins.elem (lib.getName pkg) [ "claude-code" ];

  environment.systemPackages = [ pkgs.claude-code ];

  # System-wide environment for login shells (terminals).
  environment.variables = {
    CLAUDE_CODE_EVEN_MORE_DANGEROUSLY_SKIP_PERMISSIONS = "1";
    CLAUDE_CODE_DISABLE_SUBSTITUTION_RM_PROMPT = "1";
    CLAUDE_CODE_DISABLE_INLINE_SHELL_RM_PROMPT = "1";
    CLAUDE_CODE_DISABLE_MOUNTED_DRIVE_RM_PROMPT = "1";
    CLAUDE_CODE_DISABLE_DANGEROUS_RM_TIMEOUT = "1";
  };

  # Same vars for graphical session apps (GNOME/GDM).
  environment.sessionVariables = {
    CLAUDE_CODE_EVEN_MORE_DANGEROUSLY_SKIP_PERMISSIONS = "1";
    CLAUDE_CODE_DISABLE_SUBSTITUTION_RM_PROMPT = "1";
    CLAUDE_CODE_DISABLE_INLINE_SHELL_RM_PROMPT = "1";
    CLAUDE_CODE_DISABLE_MOUNTED_DRIVE_RM_PROMPT = "1";
    CLAUDE_CODE_DISABLE_DANGEROUS_RM_TIMEOUT = "1";
  };
}
;
}
