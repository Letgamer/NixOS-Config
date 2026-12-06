{
  pkgs,
  lib,
  ...
}: {
  boot = {
    loader = {
      systemd-boot = {
        enable = true;
        configurationLimit = 2;
      };
      timeout = 1;
      efi.canTouchEfiVariables = true;
    };
    bcache.enable = false;
    kexec.enable = false;

    # Silent boot
    consoleLogLevel = 0;
  };

  # Enable the systemd job boot animation
  services.bootvine.enable = true;
  # Enable kmscon for a better design
  services.kmscon = {
    enable = true;
    config = {
      hwaccel = true;
      libseat = true;
      font-name = lib.mkForce "JetBrainsMono Nerd Font Mono";
      font-size = lib.mkForce 28;
      xkb-layout = "de";
      screen = "[HDMI-A-1]disabled";
      mode = "[DP-3]2560x1440";
    };
  };

  # Modernize the boot process
  system.nixos-init.enable = true;
  system.etc.overlay.enable = true;
  services.userborn.enable = true;
  system.tools.nixos-generate-config.enable = false;
  services.lvm.enable = false;
}
