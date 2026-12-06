{username, ...}: {
  programs.hyprland = {
    enable = true;
    withUWSM = true; # recommended for most users
    xwayland.enable = true; # enable x11 legacy support
  };

  security.pam.services.hyprlock = {};

  services.udisks2.enable = true;

  environment.sessionVariables = {
    UWSM_SILENT_START = "2";
  };

  # Auto startup of hyprland via greetd -> uwsm -> hyprland
  services.greetd = {
    enable = true;
    settings = {
      general.source_profile = false;
      initial_session = {
        command = "uwsm start -g -1 hyprland-uwsm.desktop";
        user = "${username}";
      };
      default_session = {
        # If Hyprland dies, just start it again automatically
        command = "uwsm start hyprland-uwsm.desktop";
        user = "${username}";
      };
    };
  };
}
