{
  config,
  pkgs,
  lib,
  ...
}:
let
  c = config.lib.stylix.colors;
  hex = color: "0xFF${color}";
  wallpaper = ./wallpapers/wallpaper.jpg;
in
{
  home.packages = [
    pkgs.impala
    pkgs.wl-clipboard
    pkgs.rose-pine-hyprcursor
  ];

  # Needed for Hyprpicker and hyprpolkitagent, TODO: upstream to stylix
  # https://wiki.hypr.land/Hypr-Ecosystem/hyprtoolkit/
  # https://wiki.hypr.land/Hypr-Ecosystem/hyprlauncher/
  # TODO: https://github.com/nix-community/home-manager/pull/9737/changes
  xdg.configFile."hypr/hyprtoolkit.conf".text = ''
    background = ${hex c.base00}
    base = ${hex c.base01}
    alternate_base = ${hex c.base02}
    text = ${hex c.base05}
    bright_text = ${hex c.base06}
    accent = ${hex c.base0D}
    accent_secondary = ${hex c.base0E}
  '';

  xdg.configFile."uwsm/env".text = ''
    export NIXPKGS_ALLOW_UNFREE=1
    export NIXOS_OZONE_WL=1

    export QT_WAYLAND_DISABLE_WINDOWDECORATION=1
    export _JAVA_AWT_WM_NONREPARENTING=1
  '';

  # https://wiki.nixos.org/wiki/Secret_Service
  # Activate dssd: https://github.com/ylxdzsw/dssd
  systemd.user.packages = [ pkgs.dssd ];
  # Manually bridge the DBus service because upstream put it in system-services
  xdg.dataFile."dbus-1/services/org.freedesktop.secrets.service".source =
    "${pkgs.dssd}/share/dbus-1/system-services/org.freedesktop.secrets.service";
  # dbus.packages = [pkgs.dssd];

  #programs.impala.enable = true;

  services.hyprpaper = {
    enable = true;
    settings = {
      splash = false; # disable the default splash screen
      ipc = false;
      wallpaper = {
        monitor = "";
        path = "${wallpaper}";
      };
    };
  };

  services.hyprlauncher.enable = true;

  # Configure Volume and Brightness Notification https://github.com/emersion/mako/wiki/Volume-change-notification
  services.mako = {
    enable = true;
    settings = {
      border-radius = 10;
      default-timeout = 4 * 1000;
      ignore-timeout = 1;

      # Volume notification rule
      "app-name=osd" = {
        layer = "overlay";
        history = 0;
        anchor = "top-center";
        group-by = "app-name";
        format = "<b>%s</b>\\n%b";
      };

      # Prevent notifications from Spotify
      "app-name=Spotify" = {
        invisible = 1; # Hide Spotify notifications
      };

      # Only show latest grouped notification
      "app-name=osd group-index=0" = {
        invisible = 0;
      };

      # Add eye strain alerts
      "app-name=eye-break" = {
        layer = "overlay";
        anchor = "center";
        width = 800;
        height = 250;
        padding = 40;
        default-timeout = 20 * 1000;
        border-size = 3;
        border-radius = 24;
        font = "Sans 20";
        text-alignment = "center";
        history = 0;
        format = ''<span size="xx-large" weight="bold">%s</span>\n\n<span size="medium">%b</span>'';
      };
    };
  };

  systemd.user.services.eye-break = {
    Unit = {
      Description = "20-20-20 Eye Break Notification";
    };
    Service = {
      Type = "oneshot";
      ExecStart = ''
        ${lib.getExe pkgs.libnotify} \
          -a "eye-break" \
          "👀 Eye Break" \
          "Look away from your screen for 20 seconds!"
      '';
    };
  };

  systemd.user.timers.eye-break = {
    Unit = {
      Description = "Run eye-break notification every 20 minutes";
      PartOf = [ "graphical-session.target" ];
      After = [ "graphical-session.target" ];
    };
    Timer = {
      OnActiveSec = "20m";
      OnUnitActiveSec = "20m";
      AccuracySec = "1s";
    };
    Install = {
      WantedBy = [ "graphical-session.target" ];
    };
  };

  programs.hyprlock = {
    enable = true;

    settings = {
      general = {
        hide_cursor = true;
        ignore_empty_input = true;
      };

      background = {
        monitor = "";
        path = "${wallpaper}";
        blur_passes = 2;
      };

      # Time
      label = {
        monitor = "";
        text = "$TIME";
        font_size = 100;
        font_family = "JetBrains Mono Extrabold";
        position = "0, 20%";
      };

      input-field = {
        monitor = "";
        size = "11%, 4%";

        dots_size = 0.2;
        dots_spacing = 0.35;

        fade_on_empty = false;

        placeholder_text = "Input Password...";

        position = "0, -10%";
      };
    };
  };

  services.hypridle = {
    enable = true;
    settings = {
      general = {
        lock_cmd = "${lib.getExe' pkgs.procps "pidof"} hyprlock || ${lib.getExe pkgs.hyprlock}";
        before_sleep_cmd = "${lib.getExe' pkgs.systemd "loginctl"} lock-session";
        after_sleep_cmd = "${lib.getExe' pkgs.hyprland "hyprctl"} dispatch dpms on";
      };

      listener = [
        # 5 min – Lock session
        {
          timeout = 300;
          on-timeout = "${lib.getExe' pkgs.systemd "loginctl"} lock-session && ${lib.getExe' pkgs.systemd "systemctl"} --user stop eye-break.timer";
          on-resume = "${lib.getExe' pkgs.systemd "systemctl"} --user start eye-break.timer";
        }
        # 10 min – Dim screen
        {
          timeout = 600;
          on-timeout = "${lib.getExe pkgs.brightnessctl} -s set 10";
          on-resume = "${lib.getExe pkgs.brightnessctl} -r";
        }
        # 30 min – Suspend
        {
          timeout = 1800;
          on-timeout = "${lib.getExe' pkgs.systemd "systemctl"} suspend";
        }
      ];
    };
  };

  services.clipse = {
    enable = true;
  };

  services.udiskie.enable = true;

  # hyprpolkitagent is a polkit authentication daemon. It is required for GUI applications to be able to request elevated privileges.
  services.hyprpolkitagent.enable = true;
}
