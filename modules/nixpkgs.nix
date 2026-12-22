{
  lib,
  outputs,
  inputs,
  config,
  pkgs,
  username,
  ...
}: {
  nixpkgs = {
    overlays = [
      # Add overlays your own flake exports (from overlays and pkgs dir):
      outputs.overlays.additions
      outputs.overlays.modifications
      outputs.overlays.unstable-packages
      inputs.firefox-addons.overlays.default
    ];
    # Configure your nixpkgs instance
    config = {
      # Disable if you don't want unfree packages
      allowUnfree = true;
      allowBroken = true;
      allowUnsupportedSystem = true;
      # The following three should not be in here:
      rocmSupport = true;
      microsoftVisualStudioLicenseAccepted = true;
      warnUndeclaredOptions = true;
    };
    hostPlatform = "x86_64-linux";
  };

  nix = let
    flakeInputs = lib.filterAttrs (_: lib.isType "flake") inputs;
  in {
    settings = {
      # Enable flakes and new 'nix' command
      experimental-features = [
        "auto-allocate-uids"
        "cgroups"
        "nix-command"
        "flakes"
      ];
      # Opinionated: disable global registry
      flake-registry = "";
      builders-use-substitutes = true;
      auto-optimise-store = true;
      log-lines = 20;
      max-jobs = "auto";
      # Don't warn about dirty flakes and accept flake configs by default
      accept-flake-config = true;
      warn-dirty = false;

      eval-cache = true;

      # for systemd-nspawn tests
      auto-allocate-uids = true;
      system-features = ["uid-range"];
    };
    # Opinionated: disable channels
    channel.enable = false;

    # Opinionated: make flake registry and nix path match flake inputs
    registry =
      lib.mapAttrs (_: flake: {inherit flake;}) flakeInputs
      // {
        n.flake = inputs.nixpkgs;
        u.flake = inputs.nixpkgs-unstable;
      };
    nixPath = lib.mapAttrsToList (n: _: "${n}=flake:${n}") flakeInputs;
  };

  # Enables the nixpkgs-multiverse
  multiverse.enable = true;

  programs.nh = {
    enable = true;
    clean.enable = true;
    clean.extraArgs = "--keep 5 --keep-since 3d";
    flake = "/home/${username}/NixOS-Config";
  };

  # Enable AppImage support
  programs.appimage = {
    enable = true;
    binfmt = true;
  };

  # Enable Flatpak support
  services.flatpak.enable = true;

  systemd.services.flatpak-flathub = {
    description = "Add Flathub Flatpak remote";

    after = ["network-online.target"];
    wants = ["network-online.target"];

    unitConfig = {
      # Skip this unit completely if the Flathub remote GPG key already exists
      ConditionPathExists = "!/var/lib/flatpak/repo/flathub.trustedkeys.gpg";
    };

    serviceConfig = {
      Type = "oneshot";
      Restart = "on-failure";
      RestartSec = "10s";
    };

    script = ''
      ${lib.getExe pkgs.flatpak} remote-add --system --if-not-exists flathub \
        https://dl.flathub.org/repo/flathub.flatpakrepo
    '';
  };

  systemd.timers.flatpak-flathub = {
    description = "Trigger Flathub remote setup after boot";
    wantedBy = ["timers.target"];
    timerConfig = {
      OnActiveSec = "5s";
      Unit = "flatpak-flathub.service";
    };
  };

  # For non-NixOs compatability
  programs.nix-ld.enable = true;
  services.envfs.enable = true;
  environment.systemPackages = with pkgs; [
    steam-run
    flatpak-builder
    # Enables the nixpkgs-multiverse cli
    inputs.multiverse.packages.${pkgs.stdenv.hostPlatform.system}.mvs
  ];

  # Reducing the closure size of the system
  documentation.doc.enable = false;
  documentation.nixos.enable = false;
  documentation.info.enable = false;

  environment.defaultPackages = [];
  services.speechd.enable = false;
  fonts.enableGhostscriptFonts = false;
  fonts.enableDefaultPackages = false;

  # Disable all SUID Binaries
  security.run0.enable = true;
  security.run0.enableSudoAlias = true;
  security.run0.persistentAuth.enable = true;
  security.sudo.enable = false;
  security.account-utils.enable = true;
  security.polkit.enablePkexecWrapper = false;
  services.defused = {
    enable = true;
    allowOther = true;
  };
  # Disable the wrappers!
  security.enableWrappers = lib.mkForce false;

  # FUSE looks for the binary in this directory
  systemd.tmpfiles.rules = [
    "d /run/wrappers 0755 root root -"
    "d /run/wrappers/bin 0755 root root -"
    "L+ /run/wrappers/bin/fusermount3 - - - - ${lib.getExe' config.services.defused.package "fusermount3"}"
  ];

  # Disable SUID
  systemd.settings.Manager = {
    NoNewPrivileges = true;
    DefaultRestrictSUIDSGID = true;
  };
  boot.initrd.systemd.settings.Manager = {
    NoNewPrivileges = true;
    DefaultRestrictSUIDSGID = true;
  };
}
