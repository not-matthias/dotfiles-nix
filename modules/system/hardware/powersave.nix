# Based on these:
# - https://wiki.archlinux.org/title/Power_management and
# - https://gist.github.com/LarryIsBetter/218fda4358565c431ba0e831665af3d1
#
# Other references:
# - https://github.com/bendlas/nixos-config/blob/d05515c44257ef4b06bfc4020e556204ef128873/power-savings.nix#L15
# - https://github.com/Baitinq/nixos-config/blob/79e683455118545ac5c4a2ad7c6101b94debf07f/modules/power-save/default.nix#L18
{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.hardware.powersave;

  # Keep cells below full to reduce wear; raise to 100 before travel days.
  chargeLimitPercent = "80";

  sysctlBin = "${pkgs.procps}/bin/sysctl";

  # Detect current power state and apply the matching sysctl profile.
  # Switches between performance (AC) and powersave (battery) values.
  #
  # dirty_ratio            - % of RAM allowed dirty before processes block on writes
  # dirty_background_ratio - % of RAM allowed dirty before background flushing starts
  # dirty_writeback_centisecs - how often the kernel flusher wakes up (in 1/100s)
  # dirty_expire_centisecs - how long dirty pages stay in memory before forced write (in 1/100s)
  # laptop_mode            - batches disk writes to allow longer disk idle time (0=off, 5=aggressive)
  # swappiness             - how aggressively the kernel swaps pages to disk (0-200, lower=less swap)
  # overcommit_memory      - 0=heuristic deny, 1=always allow (risks OOM), 2=strict limit
  # overcommit_ratio       - % of RAM for overcommit (only applies when overcommit_memory=2)
  # vfs_cache_pressure     - how aggressively the kernel reclaims inode/dentry caches (lower=keep longer)
  #
  # References:
  # - https://lonesysadmin.net/2013/12/22/better-linux-disk-caching-performance-vm-dirty_ratio/
  # - https://wiki.archlinux.org/title/Power_management#Writeback_Time
  # - https://www.kernel.org/doc/Documentation/laptops/laptop-mode.txt
  powerSysctlScript = pkgs.writeShellScript "power-sysctl" ''
    ac_online=$(cat /sys/class/power_supply/AC*/online 2>/dev/null || echo "1")

    if [ "$ac_online" = "1" ]; then
      # Performance profile (AC)
      ${sysctlBin} vm.dirty_ratio=10
      ${sysctlBin} vm.dirty_background_ratio=5
      ${sysctlBin} vm.dirty_writeback_centisecs=500
      ${sysctlBin} vm.dirty_expire_centisecs=1500
      ${sysctlBin} vm.laptop_mode=0
      ${sysctlBin} vm.swappiness=10
      ${sysctlBin} vm.overcommit_memory=0
      ${sysctlBin} vm.vfs_cache_pressure=50
    else
      # Powersave profile (battery)
      ${sysctlBin} vm.dirty_ratio=20
      ${sysctlBin} vm.dirty_background_ratio=10
      ${sysctlBin} vm.dirty_writeback_centisecs=6000
      ${sysctlBin} vm.dirty_expire_centisecs=6000
      ${sysctlBin} vm.laptop_mode=5
      ${sysctlBin} vm.swappiness=1
      ${sysctlBin} vm.vfs_cache_pressure=100
    fi
  '';

  # Adaptive backlight management: 0 = off, 4 = strongest. Lowers backlight
  # power and adjusts colors to compensate; only used on battery.
  panelPowerSavingsBattery = "3";
  panelPowerSavingsAc = "0";

  panelPowerSavingsScript = pkgs.writeShellScript "panel-power-savings" ''
    ac_online=$(cat /sys/class/power_supply/AC*/online 2>/dev/null || echo "1")
    level=${panelPowerSavingsBattery}
    [ "$ac_online" = "1" ] && level=${panelPowerSavingsAc}

    for f in /sys/class/drm/card*-eDP-*/amdgpu/panel_power_savings; do
      [ -w "$f" ] || continue
      echo "$level" > "$f"
    done
  '';
in {
  options.hardware.powersave.enable = lib.mkEnableOption "Powersave Configuration";

  config = lib.mkIf cfg.enable {
    environment.systemPackages = with pkgs; [
      powertop
    ];

    boot.kernel.sysctl = {
      # Disable Watchdog, can lead to significant power savings
      # See: https://wiki.archlinux.org/title/Power_management#Disabling_NMI_watchdog
      "kernel.nmi_watchdog" = 0;
    };

    # Deepest PCIe link power states (L1 substates) for NVMe and Wi-Fi.
    boot.kernelParams = ["pcie_aspm.policy=powersupersave"];

    # Re-apply panel savings and sysctls on AC/battery switches; set the charge
    # limit and enable PCI runtime PM once at device add.
    services.udev.extraRules = ''
      SUBSYSTEM=="power_supply", ATTR{type}=="Mains", RUN+="${panelPowerSavingsScript}", RUN+="${powerSysctlScript}"
      ACTION=="add", SUBSYSTEM=="power_supply", ATTR{type}=="Battery", ATTR{charge_control_end_threshold}="${chargeLimitPercent}"
      ACTION=="add", SUBSYSTEM=="pci", ATTR{power/control}="auto"
    '';

    systemd.services.panel-power-savings = {
      description = "Apply panel power savings for the current power source";
      wantedBy = ["multi-user.target"];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        ExecStart = panelPowerSavingsScript;
      };
    };

    # Apply correct sysctl profile on boot
    systemd.services.power-sysctl = {
      description = "Apply power-aware sysctl values";
      wantedBy = ["multi-user.target"];
      after = ["sysinit.target"];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        ExecStart = powerSysctlScript;
      };
    };

    services = {
      tuned.enable = false;
      power-profiles-daemon.enable = false;
      thermald.enable = false;
      # Disable TLP — nixos-hardware's framework module enables it, but it conflicts
      # with auto-cpufreq and overrides our governor/EPP/sysctl settings on battery.
      tlp.enable = lib.mkForce false;
    };
    programs.auto-cpufreq = {
      enable = true;
      settings = {
        battery = {
          governor = "powersave";
          platform_profile = "low-power";
          turbo = "never";
          energy_performance_preference = "power";
        };
        charger = {
          governor = "powersave";
          platform_profile = "balanced";
          energy_performance_preference = "balance_performance";
          turbo = "auto";
        };
        # Any online USB-C port (hub, phone, 5 V source) counts as "charging" and
        # selects the charger profile while the battery discharges; trust ACAD only.
        power_supply_ignore_list.ucsi = "ucsi-source-psy";
      };
    };

    powerManagement = {
      enable = true;
      powertop.enable = false;
      cpuFreqGovernor = lib.mkDefault "powersave";
    };

    # Allow passwordless auto-cpufreq --force for bar/Walker toggles
    security.sudo.extraRules = [
      {
        users = ["not-matthias"];
        commands = [
          {
            command = "/run/current-system/sw/bin/auto-cpufreq --force *";
            options = ["NOPASSWD"];
          }
        ];
      }
    ];

    programs.fish.shellAbbrs."cpuf" = "sudo systemctl restart auto-cpufreq.service";
  };
}
