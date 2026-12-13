{ ... }:
{
  flake.modules.nixos.vm-nfs = {
  config,
  pkgs,
  lib,
  ...
}:

let
  server = "198.222.0.5"; # use 192.168.50.59 for LAN
  mountPoint = "/mnt/vm-ubuntu";

  nfsMountOptions = [
    "nfsvers=4.2"
    "rw"
    "soft"
    "timeo=100"
    "retrans=2"
    "noatime"
    "_netdev"
    "nofail"
    "x-systemd.mount-timeout=30s"
    "x-systemd.requires=network-online.target"
    "x-systemd.after=network-online.target"
  ];
in
{
  boot.supportedFilesystems = [
    "nfs"
    "nfs4"
  ];

  fileSystems.${mountPoint} = {
    device = "${server}:/";
    fsType = "nfs4";
    options = nfsMountOptions;
  };

  systemd.services.nfs-vm-ubuntu-watch = {
    description = "Remount the NFS home export after connectivity is restored";
    wantedBy = [ "multi-user.target" ];
    wants = [ "network-online.target" ];
    after = [
      "network-online.target"
      "remote-fs.target"
    ];

    path = with pkgs; [
      bash
      coreutils
      systemd
      util-linux
    ];

    serviceConfig = {
      Type = "simple";
      Restart = "always";
      RestartSec = 5;
      ExecStart = pkgs.writeShellScript "nfs-vm-ubuntu-watch" ''
        set -u

        mountpoint=${lib.escapeShellArg mountPoint}
        server=${lib.escapeShellArg server}
        unit="$(systemd-escape --path --suffix=mount "$mountpoint")"

        log() { echo "[nfs-vm-ubuntu-watch] $*"; }

        mounted_and_healthy() {
          mountpoint -q "$mountpoint" || return 1
          timeout 10 stat -f "$mountpoint" >/dev/null 2>&1
        }

        server_reachable() {
          timeout 3 bash -c "exec 3<>/dev/tcp/$server/2049" 2>/dev/null
        }

        while true; do
          if mounted_and_healthy; then
            sleep 15
            continue
          fi

          if mountpoint -q "$mountpoint"; then
            log "NFS mount is stale, forcing unmount"
            umount -f -l "$mountpoint" 2>/dev/null || true
          fi

          if server_reachable; then
            log "server reachable, mounting $mountpoint"
            systemctl stop "$unit" 2>/dev/null || true
            systemctl reset-failed "$unit" 2>/dev/null || true
            systemctl start "$unit" 2>/dev/null \
              || log "mount failed, will retry"
          fi

          sleep 5
        done
      '';
    };
  };
}
;
}
