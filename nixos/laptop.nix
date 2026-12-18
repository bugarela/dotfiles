{ pkgs, ... }:
{
  imports = [ ./hardware/laptop.nix ];

  networking.hostName = "bugarela"; # Define your hostname.

  # This machine initiates connections only; no tailnet service is needed here.
  services.tailscale.extraSetFlags = [ "--shields-up=true" ];

  services.libinput.touchpad = {
    naturalScrolling = true;
    accelSpeed = "+0.5";
  };

  # Xserver basic
  services.xserver = {
    dpi = 144;
  };

  # After some resumes, iris's submit to the xe kernel driver fails with an
  # error it doesn't treat as recoverable, and it aborts; inside glamor that
  # takes Xorg and the whole session down. The patch replaces the exec queue
  # instead and logs the error to /var/log/X.0.log. Turning glamor off
  # (AccelMethod "none") avoided the crash but also disabled DRI3, which left
  # every GL/Vulkan app rendering on the CPU.
  hardware.graphics.package = pkgs.mesa.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [ ./patches/mesa-iris-xe-recover-failed-submit.patch ];
  });

  # The xe fixes for exec queues across suspend/resume (GuC suspend timeouts,
  # queue bans during PM suspend) landed in mainline in 2026 and aren't in the
  # 6.18 LTS branch; without them the render engine is reset after resume.
  boot.kernelPackages = pkgs.linuxPackages_latest;

  # Backlight control
  hardware.acpilight.enable = true;
  services.acpid.enable = true;
  services.acpid.handlers = {
    brightness-up = {
      action = "/run/current-system/sw/bin/xbacklight -inc 5";
      event = "video/brightnessup.*";
    };
    brightness-down = {
      action = "/run/current-system/sw/bin/xbacklight -dec 5";
      event = "video/brightnessdown.*";
    };
  };

  services.power-profiles-daemon.enable = true;

  # services.tlp = {
  #   enable = true;
  #   settings = {
  #     CPU_SCALING_GOVERNOR_ON_AC = "performance";
  #     CPU_SCALING_GOVERNOR_ON_BAT = "powersave";

  #     CPU_ENERGY_PERF_POLICY_ON_BAT = "power";
  #     CPU_ENERGY_PERF_POLICY_ON_AC = "performance";

  #     CPU_MIN_PERF_ON_AC = 0;
  #     CPU_MAX_PERF_ON_AC = 100;
  #     CPU_MIN_PERF_ON_BAT = 0;
  #     CPU_MAX_PERF_ON_BAT = 20;

  #     # Optional helps save long term battery health
  #     # START_CHARGE_THRESH_BAT0 = 40; # 40 and bellow it starts to charge
  #     # STOP_CHARGE_THRESH_BAT0 = 80;  # 80 and above it stops charging
  #   };
  # };

  powerManagement = {
    enable = true;
    powertop.enable = true;
  };

  services.logind.settings.Login = {
    HandleLidSwitch = "suspend";
    HandleLidSwitchExternalPower = "lock";
    HandleLidSwitchDocked = "ignore";
  };

  # No explicit lock-before-sleep service: xss-lock (-s $XDG_SESSION_ID) holds a
  # logind sleep inhibitor and locks via xsecurelock before suspend.
  # HandleLidSwitch (suspend) and HandleLidSwitchExternalPower (lock) both route
  # through that path.
}
