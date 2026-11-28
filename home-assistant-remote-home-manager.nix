{
  config,
  lib,
  pkgs,
  ...
}:
let
  remoteHomeAssistantBinaryNames = [
    "ha-light"
    "ha-light-scene-cycle"
    "ha-ac-toggle"
  ];

  makeRemoteHomeAssistantWrapper =
    remoteBinaryName:
    pkgs.writeShellApplication {
      name = remoteBinaryName;
      runtimeInputs = [ pkgs.openssh ];
      text = ''
        exec ssh ${lib.escapeShellArg config.homeAssistant.remoteSshHost} -- ${remoteBinaryName} "$@"
      '';
    };
in
{
  options.homeAssistant.remoteSshHost = lib.mkOption {
    type = lib.types.str;
    description = "SSH destination that runs the local Home Assistant commands.";
  };

  config.home.packages = map makeRemoteHomeAssistantWrapper remoteHomeAssistantBinaryNames;
}
