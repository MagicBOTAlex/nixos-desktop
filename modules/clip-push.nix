{ ... }:
{
  flake.modules.nixos.clip-push = # Mirror clipboard images from this desktop to the OpenCode sandbox, so
# Ctrl+V there attaches the screenshot instead of answering
# "Clipboard read is not supported on this system".
#
# The sandbox cannot reach into this machine's clipboard (SSH has no clipboard
# channel and channels are client-initiated), so this pushes on change: an
# image on the clipboard is POSTed to the sandbox's clip-inbox receiver, and
# when the clipboard stops holding an image the remote inbox is cleared, so a
# stale screenshot is never pasted.
{ pkgs, ... }:
let
  clipPush = pkgs.writeShellApplication {
    name = "clip-push";
    runtimeInputs = with pkgs; [
      openssh
      curl
      wl-clipboard
      coreutils
      gnugrep
    ];
    text = ''
      host="''${CLIP_PUSH_HOST:-metal@192.168.50.59}"
      ssh_port="''${CLIP_PUSH_SSH_PORT:-2222}"
      inbox_port="''${CLIP_INBOX_PORT:-8787}"
      poll="''${CLIP_PUSH_INTERVAL:-0.7}"
      url="http://127.0.0.1:$inbox_port/"

      tmp="$(mktemp)"
      trap 'rm -f "$tmp"' EXIT

      last=""
      state="idle"

      while :; do
        # systemd --user normally passes this; fall back to the socket itself.
        if [ -z "''${WAYLAND_DISPLAY:-}" ]; then
          for candidate in "''${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"/wayland-*; do
            case "$candidate" in *.lock) continue ;; esac
            if [ -S "$candidate" ]; then
              export WAYLAND_DISPLAY="$candidate"
              break
            fi
          done
        fi

        : >"$tmp"
        mime="$(wl-paste --list-types 2>/dev/null | grep -m1 '^image/' || true)"
        if [ -n "''${mime:-}" ]; then
          wl-paste --type "$mime" >"$tmp" 2>/dev/null || true
        fi

        if [ -s "$tmp" ]; then
          hash="$(sha256sum "$tmp" | cut -d' ' -f1)"
          if [ "$hash" != "$last" ]; then
            if ssh -o BatchMode=yes -p "$ssh_port" "$host" \
              "curl -sf --data-binary @- '$url'" <"$tmp" >/dev/null 2>&1; then
              last="$hash"
              state="image"
            fi
          fi
        elif [ "$state" = "image" ]; then
          if ssh -o BatchMode=yes -p "$ssh_port" "$host" \
            "curl -sf -X DELETE '$url'" >/dev/null 2>&1; then
            last=""
            state="idle"
          fi
        fi

        sleep "$poll"
      done
    '';
  };
in
{
  systemd.user.services.clip-push = {
    description = "Push clipboard images to the OpenCode sandbox (Ctrl+V there)";
    wantedBy = [ "default.target" ];

    startLimitIntervalSec = 0;
    startLimitBurst = 0;

    serviceConfig = {
      ExecStart = "${clipPush}/bin/clip-push";
      Restart = "always";
      RestartSec = 3;
    };
  };
}
;
}
