{
  nixpkgs,
  system,
  nixosModules,
  homeManagerModules,
}:
let
  inherit (nixpkgs) lib;
  pkgs = nixpkgs.legacyPackages.${system};
  homeAssistantConfiguration =
    (nixpkgs.lib.nixosSystem {
      modules = [
        nixosModules.default
        {
          nixpkgs.hostPlatform = system;
          system.stateVersion = "26.05";
          virtualisation.docker.enable = true;
          homeAssistant = {
            configDirectory = "/var/lib/example/config";
            pipDependenciesDirectory = "/var/lib/example/dependencies";
          };
        }
      ];
    }).config;
  homeAssistantContainer =
    homeAssistantConfiguration.virtualisation.oci-containers.containers.homeassistant;

  mkEvalCheck =
    name: assertion: message:
    if assertion then pkgs.runCommandLocal "check-${name}" { } "touch $out" else throw message;

  packageFixture =
    fixturePkgs: module: deployment:
    (lib.evalModules {
      specialArgs.pkgs = fixturePkgs;
      modules = [
        module
        { options.home.packages = lib.mkOption { type = lib.types.listOf lib.types.package; }; }
        { config.homeAssistant = deployment; }
      ];
    }).config.home.packages;

  localCommandPackages = packageFixture pkgs homeManagerModules.default {
    airConditionerEntityId = "climate.example";
    lightEntityIds = [
      "light.office"
      "light.hallway"
    ];
    tokenFile = "~/.config/example/token";
    mideaConfigEntriesFile = "~/.config/example/config-entries";
  };
  fakeOpenSsh = pkgs.writeShellScriptBin "ssh" ''
    printf '%s\n' "$@"
  '';
  remoteCommandPackages =
    packageFixture (pkgs // { openssh = fakeOpenSsh; }) homeManagerModules.remote
      {
        remoteSshHost = "test-host";
      };

  localCommands = pkgs.symlinkJoin {
    name = "home-assistant-local-test-commands";
    paths = localCommandPackages;
  };
  remoteCommands = pkgs.symlinkJoin {
    name = "home-assistant-remote-test-commands";
    paths = remoteCommandPackages;
  };
in
{
  python-unit-tests =
    pkgs.runCommand "home-assistant-python-unit-tests"
      {
        nativeBuildInputs = [ (pkgs.python312.withPackages (packages: [ packages.pytest ])) ];
        source = ../.;
      }
      ''
        cd "$source"
        pytest -q -p no:cacheprovider __tests__/unit
        touch "$out"
      '';

  packaged-commands = pkgs.runCommand "home-assistant-packaged-commands" { } ''
    for command in ha-ac ha-ac-recover-ip ha-ac-toggle ha-light ha-light-scene-cycle; do
      test -x "${localCommands}/bin/$command"
    done
    if "${localCommands}/bin/ha-light" > usage 2>&1; then
      exit 1
    fi
    grep -Fx 'Targets: office, hallway, all' usage
    for command in ha-ac-toggle ha-light ha-light-scene-cycle; do
      "${remoteCommands}/bin/$command" 'argument with spaces' > actual
      printf '%s\n' test-host -- "$command" 'argument with spaces' > expected
      diff -u expected actual
    done
    test "$(ls -1 "${remoteCommands}/bin" | wc -l)" -eq 3
    touch "$out"
  '';
}
// lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
  home-assistant-uses-the-shared-docker-engine =
    mkEvalCheck "home-assistant-uses-the-shared-docker-engine"
      (
        homeAssistantConfiguration.virtualisation.oci-containers.backend == "docker"
        && homeAssistantConfiguration.virtualisation.docker.enable
        && !homeAssistantConfiguration.virtualisation.podman.enable
        && homeAssistantConfiguration.systemd.services ? docker-homeassistant
        && !(homeAssistantConfiguration.systemd.services ? podman-homeassistant)
      )
      "Home Assistant must share the existing Docker engine and stop declaring a separate Podman runtime";

  home-assistant-preserves-its-state-and-lan-access =
    mkEvalCheck "home-assistant-preserves-its-state-and-lan-access"
      (
        homeAssistantContainer.volumes == [
          "/var/lib/example/config:/config"
          "/var/lib/example/dependencies:/deps"
        ]
        && homeAssistantContainer.environment.PYTHONPATH == "/deps"
        && builtins.elem "--network=host" homeAssistantContainer.extraOptions
        && lib.hasPrefix "ghcr.io/home-assistant/home-assistant:2026.3.4@sha256:" homeAssistantContainer.image
      )
      "Moving Home Assistant to Docker must preserve its existing application version, configuration, Midea dependencies and host networking";
}
