{ ... }:
{
  flake.modules.nixos.silence = {
  config,
  pkgs,
  lib,
  ...
}:

{
  # Silence tuning, added 2026-12-10, updated 2026-12-13.
  # Hardware: Ryzen 7 9800X3D, Gigabyte B650 EAGLE AX (IT8689E),
  #           RTX 4080 SUPER (primary GPU), GTX 1660 SUPER + iGPU idle.
  #
  # Fans left on BIOS Smart Fan: it87 manual PWM was tested
  # extensively 2026-12-13 -- duty 0 vs 255 under a 30s all-core burn
  # differed by ~1 C (no physical effect, tach frozen in manual mode).
  # So: reduce heat at the source (EPP, Curve Optimizer, GPU power cap)
  # and let the BIOS curves run slower. If CoolerControl cannot control
  # the IT8689E either, remove programs.coolercontrol.enable below.

  # Make the IT8689E visible to hwmon/lm-sensors after reboot.
  # Without ignore_resource_conflict, it87 probe fails on Gigabyte
  # boards: ACPI reserves the same IO range (\GSA1.SIO1).
  boot.kernelModules = [ "it87" ];
  boot.extraModprobeConfig = ''
    options it87 ignore_resource_conflict=1
  '';

  services.power-profiles-daemon.enable = true;

  # PPD "balanced" sets EPP=balance_performance (boosty idle), and PPD
  # re-applies it on profile activations (login/AC events), so a boot
  # oneshot is not enough -- enforce balance_power in a loop, unless
  # the user explicitly picked the performance profile (e.g. `boost`).
  systemd.services.cpu-epp-balance-power = {
    description = "Enforce amd-pstate EPP=balance_power (quiet) unless performance profile";
    after = [ "power-profiles-daemon.service" ];
    requires = [ "power-profiles-daemon.service" ];
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      Type = "simple";
      Restart = "on-failure";
      RestartSec = 5;
      ExecStart = "${pkgs.writeShellScript "cpu-epp-balance-power" ''
        export PATH=/run/current-system/sw/bin:$PATH
        powerprofilesctl set balanced || true
        while true; do
          prof=$(powerprofilesctl get 2>/dev/null || echo balanced)
          if [ "$prof" != "performance" ]; then
            for p in /sys/devices/system/cpu/cpufreq/policy*/energy_performance_preference; do
              echo balance_power > "$p" 2>/dev/null || true
            done
          fi
          sleep 20
        done
      ''}";
    };
  };

  # Negative Curve Optimizer = per-core undervolt (Zen 5 SMU).
  # Tested 2026-12-13, 45s all-core burn (BIOS fan auto -> max):
  #   CO 0:   95.1 C pinned at limit, 5.00 GHz
  #   CO -20: 93.9 C, 5.20 GHz
  #   CO -30: 84-85 C, 5.20 GHz
  #   CO -40: 77.8 C, 5.20 GHz, + 30s single-core OK, + 5min soak clean
  #           (no WHEA/MCE), but shipped value is -30: the -40 gain is
  #           ~2 C in typical gaming loads (fan max either way in burns)
  #           and long-term light-load stability is unproven. Bump to
  #           -40 here if you accept that risk; soften to -20/-15 if
  #           the machine ever crashes under load.
  # NOTE: keep BIOS Curve Optimizer at Auto/0 -- ryzenadj and BIOS
  # values would stack.
  systemd.services.ryzenadj-co = {
    description = "Ryzen 9800X3D Curve Optimizer -30 (undervolt)";
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = "${pkgs.writeShellScript "ryzenadj-co" ''
        exec /run/current-system/sw/bin/ryzenadj --set-coall=-30
      ''}";
    };
  };

  # 4080 SUPER stock cap is 320 W. Tested 2026-12-13 with clpeak:
  #   320 W: peak 83 C, fan 100%, 52.6 TFLOPS (float avg)
  #   260 W: peak 76 C, fan 64%,  51.8 TFLOPS (-1.5%)
  #   220 W: peak 69 C, fan 57%,  sustained clocks ~2500 vs ~2650 MHz
  # 260 W costs ~1-2% compute for much lower peak fan/temp.
  # Clock locking (-lgc 2550) was tested and rejected (-5% perf, no
  # power saving); true VF-curve undervolt needs nvclock/Coolbits.
  systemd.services.nvidia-power-cap = {
    description = "Cap RTX 4080 SUPER power limit at 260W (silence)";
    after = [ "nvidia-persistenced.service" ];
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = "${pkgs.writeShellScript "nvidia-power-cap" ''
        exec /run/current-system/sw/bin/nvidia-smi -i 0 -pl 260
      ''}";
    };
  };

  # TESTED 2026-12-13 and removed: CoolerControl 5.1.1 detected the
  # IT8689E but logged "FamilyMayNeedOutOfTree" (it needs its own
  # out-of-tree kernel module, not packaged in nixpkgs) and falls back
  # to the same it87 sysfs path proven ineffective above. It could
  # drive the Nvidia GPU fans via NVML, but stock curve + 260W cap is
  # already quiet; not worth a fan-managing daemon. Revisit only with
  # the upstream kernel module built for the cachyos kernel, or use
  # BIOS Smart Fan curves for case fans.
}
;
}
