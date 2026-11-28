{
  config,
  lib,
  pkgs,
  ...
}:
let
  deployment = config.homeAssistant;
  homeAssistantPythonLibraryPath = ./scripts/lib;
  deploymentEnvironment = {
    HOME_ASSISTANT_AIR_CONDITIONER_ENTITY_ID = deployment.airConditionerEntityId;
    HOME_ASSISTANT_LIGHT_ENTITY_IDS = builtins.toJSON deployment.lightEntityIds;
    HOME_ASSISTANT_TOKEN_FILE = deployment.tokenFile;
    HOME_ASSISTANT_MIDEA_CONFIG_ENTRIES_FILE = deployment.mideaConfigEntriesFile;
  };

  mkHomeAssistantPythonScript =
    name: file:
    let
      pythonSource = pkgs.writeText "${name}-source.py" (builtins.readFile file);
    in
    pkgs.writeShellScriptBin name ''
      ${lib.concatStringsSep "\n" (
        lib.mapAttrsToList (name: value: "export ${name}=${lib.escapeShellArg value}") deploymentEnvironment
      )}
      export PYTHONPATH="${homeAssistantPythonLibraryPath}:''${PYTHONPATH:-}"
      exec ${pkgs.python312}/bin/python3 ${pythonSource} "$@"
    '';
in
{
  options.homeAssistant = {
    airConditionerEntityId = lib.mkOption {
      type = lib.types.str;
      description = "Home Assistant climate entity managed by the air conditioner commands.";
    };
    lightEntityIds = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      description = "Home Assistant light entities in command and scene-cycle order.";
    };
    tokenFile = lib.mkOption {
      type = lib.types.str;
      description = "Runtime path to the Home Assistant API token file.";
    };
    mideaConfigEntriesFile = lib.mkOption {
      type = lib.types.str;
      description = "Runtime path to the Home Assistant config entries used for Midea recovery.";
    };
  };

  config.home.packages = [
    (mkHomeAssistantPythonScript "ha-light" ./scripts/home_assistant_light_control.py)
    (mkHomeAssistantPythonScript "ha-ac" ./scripts/home_assistant_air_conditioner_control.py)
    (mkHomeAssistantPythonScript "ha-light-scene-cycle" ./scripts/home_assistant_light_scene_cycle.py)
    (mkHomeAssistantPythonScript "ha-ac-toggle" ./scripts/home_assistant_air_conditioner_toggle.py)
    (mkHomeAssistantPythonScript "ha-ac-recover-ip" ./scripts/home_assistant_air_conditioner_recover_ip.py)
  ];
}
