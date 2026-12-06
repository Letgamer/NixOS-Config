{ pkgs, lib, ... }:
let
  # https://github.com/emersion/mako/wiki/Volume-change-notification
  osd = pkgs.writeShellApplication {
    name = "osd";
    runtimeInputs = [
      pkgs.wireplumber
      pkgs.brightnessctl
      pkgs.libnotify
      pkgs.gawk
    ];
    text = ''
      mode="$1"  # "volume" or "brightness"

      case "$mode" in
        volume)
          volume_info=$(wpctl get-volume @DEFAULT_AUDIO_SINK@)
          if [[ "$volume_info" == *"[MUTED]" ]]; then
              text="Muted"
              value=0
          else
              value=$(awk '{print int($2 * 100)}' <<< "$volume_info")
              text="󰕾  Volume"
          fi
          ;;
        brightness)
          current=$(brightnessctl g)
          max=$(brightnessctl m)
          value=$(( current * 100 / max ))
          text="  Brightness"
          ;;
      esac

      notify-send -t 1000 \
        -a "osd" \
        -h string:x-canonical-private-synchronous:"$mode" \
        -h int:value:"$value" \
        "$text $value%"
    '';
  };

  hypridle-toggle = pkgs.writeShellApplication {
    name = "hypridle-toggle";
    runtimeInputs = [ pkgs.systemd ];
    text = ''
      if systemctl --user is-active --quiet hypridle.service; then
        systemctl --user stop hypridle.service
      else
        systemctl --user start hypridle.service
      fi
    '';
  };
in
{
  wayland.windowManager.hyprland = {
    enable = true;
    # set the Hyprland and XDPH packages to null to use the ones from the NixOS module
    package = null;
    portalPackage = null;
    # TODO: convert config to lua
    # Wait for 26.11 because of the waybar bug: https://github.com/Alexays/Waybar/pull/5013
    configType = "hyprlang";

    settings = {
      monitor = [
        "HDMI-A-1,1920x1080@144,0x40,1"
        "DP-3,2560x1440@164.96,1920x0,1"
      ];

      "$mainMod" = "SUPER";
      "$terminal" = "ghostty +new-window";
      "$fileManager" = "${lib.getExe' pkgs.nautilus "nautilus"}";
      "$menu" = "${lib.getExe pkgs.hyprlauncher}";

      env = [
        "HYPRCURSOR_THEME,rose-pine-hyprcursor"
        "HYPRCURSOR_SIZE,24"
      ];

      general = {
        gaps_in = 2;
        gaps_out = 5;

        border_size = 2;

        resize_on_border = true;
      };

      decoration = {
        rounding = 10;

        active_opacity = 0.98;
        inactive_opacity = 0.8;

        blur = {
          size = 3;
        };
      };

      xwayland = {
        force_zero_scaling = true;
      };

      dwindle = {
        preserve_split = true;
      };

      input = {
        kb_layout = "de";
      };

      # TODO: enable and set permissions:
      # https://wiki.hypr.land/Configuring/Variables/#ecosystem
      # https://wiki.hypr.land/Configuring/Permissions/
      ecosystem = {
        no_update_news = true;
        no_donation_nag = true;
      };

      misc = {
        disable_watchdog_warning = true;
        focus_on_activate = true;
      };

      windowrule = [
        # Custom rules for the clipboard manager
        "match:title com.clipse.clipse, float on, stay_focused on, size (monitor_w*0.50) (monitor_h*0.65)"
        # Custom Rules for Wiremix
        "match:title com.wiremix.wiremix, float on, stay_focused on, size (monitor_w*0.50) (monitor_h*0.25)"
        # Custom Rules for Impala Iwd TUI
        "match:title com.impala.impala, float on, stay_focused on, size (monitor_w*0.65) (monitor_h*0.50)"
        # Custom Rules for Bluetooth TUI
        "match:title com.bluetui.bluetui, float on, stay_focused on, size (monitor_w*0.65) (monitor_h*0.50)"
        # Make File Picker floating
        "match:class xdg-desktop-portal-gtk, float on, stay_focused on, size (monitor_w*0.50) (monitor_h*0.50)"
        # XWayland Fix
        "match:class ^$, match:title ^$, match:xwayland true, match:float true, match:fullscreen false, match:pin false, no_initial_focus on, suppress_event activatefocus"
        # Ignore maximize requests from all apps
        "match:class = .*, suppress_event = maximize"
      ];

      animations = {
        bezier = [
          "easeOutQuint,0.23,1,0.32,1"
          "easeInOutCubic,0.65,0.05,0.36,1"
          "linear,0,0,1,1"
          "almostLinear,0.5,0.5,0.75,1.0"
          "quick,0.15,0,0.1,1"
        ];
        animation = [
          "global, 1, 10, default"
          "border, 1, 5.39, easeOutQuint"
          "windows, 1, 4.79, easeOutQuint"
          "windowsIn, 1, 4.1, easeOutQuint, popin 87%"
          "windowsOut, 1, 1.49, linear, popin 87%"
          "fadeIn, 1, 1.73, almostLinear"
          "fadeOut, 1, 1.46, almostLinear"
          "fade, 1, 3.03, quick"
          "layers, 1, 3.81, easeOutQuint"
          "layersIn, 1, 4, easeOutQuint, fade"
          "layersOut, 1, 1.5, linear, fade"
          "fadeLayersIn, 1, 1.79, almostLinear"
          "fadeLayersOut, 1, 1.39, almostLinear"
        ];
      };

      bindel = [
        ", XF86AudioRaiseVolume, exec, wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%+ --limit 1 && ${lib.getExe osd} volume"
        ", XF86AudioLowerVolume, exec, wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%- && ${lib.getExe osd} volume"
        ", XF86AudioMute, exec, wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle && ${lib.getExe osd} volume"
        ", XF86MonBrightnessUp, exec, ${lib.getExe pkgs.brightnessctl} s 10%+ && ${lib.getExe osd} brightness"
        ", XF86MonBrightnessDown, exec, ${lib.getExe pkgs.brightnessctl} s 10%- && ${lib.getExe osd} brightness"
      ];

      bindl = [
        ", XF86AudioNext, exec, ${lib.getExe pkgs.playerctl} next"
        ", XF86AudioPause, exec, ${lib.getExe pkgs.playerctl} play-pause"
        ", XF86AudioPlay, exec, ${lib.getExe pkgs.playerctl} play-pause"
        ", XF86AudioPrev, exec, ${lib.getExe pkgs.playerctl} previous"
      ];

      bind = [
        "$mainMod, L, exec, ${lib.getExe' pkgs.systemd "loginctl"} lock-session && ${lib.getExe' pkgs.systemd "systemctl"} --user stop eye-break.timer"

        "$mainMod, X, exec, $terminal --confirm-close-surface=false --title=com.clipse.clipse -e clipse"
        "$mainMod, Y, exec, nmcli device status | grep -E 'tun|vpn' | awk '{print $1}' | xargs -I {} nmcli -t -f IP4.ADDRESS device show {} | cut -d: -f2 | cut -d/ -f1 | wl-copy -n"
        "$mainMod, Q, exec, $terminal"
        "$mainMod, C, killactive"
        "$mainMod+ALT, C, forcekillactive"
        "$mainMod, E, exec, $fileManager"
        "$mainMod, V, togglefloating"
        "$mainMod, SPACE, exec, $menu"
        "$mainMod, P, pseudo"
        "$mainMod, I, exec, ${lib.getExe hypridle-toggle}"
        "$mainMod, J, layoutmsg, togglesplit"
        "$mainMod, F, fullscreen"
        "$mainMod+SHIFT, C, exec, ${lib.getExe pkgs.hyprpicker} -a"

        # Move focus with mainMod + arrow keys
        "$mainMod, left, movefocus, l"
        "$mainMod, right, movefocus, r"
        "$mainMod, up, movefocus, u"
        "$mainMod, down, movefocus, d"

        # Toggle scratchpad
        "$mainMod, S, togglespecialworkspace, magic"
        "$mainMod+SHIFT, S, movetoworkspace, special:magic"

        # SCREENSHOT
        # area
        ", Print, exec, env HOME=$HOME/Pictures ${lib.getExe pkgs.grimblast} --notify --freeze copysave area"
        # current screen
        "CTRL, Print, exec, env HOME=$HOME/Pictures ${lib.getExe pkgs.grimblast} --notify --freeze copysave output"
        # all screens
        "ALT, Print, exec, env HOME=$HOME/Pictures ${lib.getExe pkgs.grimblast} --notify --freeze copysave screen"

        # Scroll through existing workspaces with mainMod + scroll
        "$mainMod, mouse_down, workspace, e+1"
        "$mainMod, mouse_up, workspace, e-1"
      ]
      ++ (builtins.concatLists (
        builtins.genList (
          x:
          let
            ws = toString (x + 1);
          in
          [
            "$mainMod, ${ws}, workspace, ${ws}"
            "$mainMod SHIFT, ${ws}, movetoworkspace, ${ws}"
            "$mainMod CTRL, ${ws}, movetoworkspacesilent, ${ws}"
          ]
        ) 9
      ));

      # Move/resize windows with mainMod + LMB/RMB and dragging
      bindm = [
        "$mainMod, mouse:272, movewindow"
        "$mainMod, mouse:273, resizewindow"
      ];
    };
  };
}
