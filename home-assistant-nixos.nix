{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (config.homeAssistant) configDirectory pipDependenciesDirectory;
  homeAssistantImage = "ghcr.io/home-assistant/home-assistant:2026.3.4@sha256:916682086154a7390114a9788782b8efb199852d4f7d47066722c2bc5d1829e6";
  mideaPackageDirectory = lib.escape [ "\\" "\"" "$" "`" ] "${pipDependenciesDirectory}/midealocal";

  installMideaLocalBeforeStart = pkgs.writeShellScript "install-midea-local-before-homeassistant" ''
    set -euo pipefail
    mkdir -p ${lib.escapeShellArg pipDependenciesDirectory}
    if [ ! -d "${mideaPackageDirectory}" ]; then
      ${pkgs.docker}/bin/docker run --rm \
        -v ${lib.escapeShellArg "${pipDependenciesDirectory}:/deps"} \
        ${homeAssistantImage} \
        pip install --target=/deps midea-local==6.5.0
    fi
  '';
in
{
  options.homeAssistant = {
    configDirectory = lib.mkOption {
      type = lib.types.str;
      description = "Host directory containing the persistent Home Assistant configuration.";
    };
    pipDependenciesDirectory = lib.mkOption {
      type = lib.types.str;
      description = "Host directory containing Python dependencies installed for the container.";
    };
  };

  config = {
    virtualisation.oci-containers = {
      backend = "docker";
      containers.homeassistant = {
        image = homeAssistantImage;
        volumes = [
          "${configDirectory}:/config"
          "${pipDependenciesDirectory}:/deps"
        ];
        environment.PYTHONPATH = "/deps";
        extraOptions = [ "--network=host" ];
      };
    };

    systemd.services.docker-homeassistant.serviceConfig.ExecStartPre = [
      installMideaLocalBeforeStart
    ];
  };
}
