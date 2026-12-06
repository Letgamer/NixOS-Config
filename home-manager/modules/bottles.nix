{
  pkgs,
  lib,
  ...
}: let
  bottleName = "default";

  script = pkgs.writeShellScript "bottles-init" ''
    set -euo pipefail

    if ! ${lib.getExe' pkgs.bottles "bottles-cli"} --json list bottles | ${lib.getExe pkgs.jq} -e 'has("${bottleName}")' >/dev/null; then
      echo "Creating bottle ${bottleName}"

      ${lib.getExe' pkgs.bottles "bottles-cli"} new \
        --bottle-name "${bottleName}" \
        --environment application \
        --arch win64
    fi
  '';
in {
  systemd.user.services.bottles-init = {
    Unit = {
      Description = "Declaratively configure Bottles";
      After = ["bottles.service"];
    };

    Install = {
      WantedBy = ["default.target"];
    };

    Service = {
      Type = "oneshot";

      ExecStart = "${script}";
    };
  };
}
