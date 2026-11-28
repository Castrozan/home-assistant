# Home Assistant

Run Home Assistant on NixOS, control lights and air conditioning from the terminal, and give agents recovery guidance.

The flake provides a Docker-backed Home Assistant service, local CLI packages, and SSH wrappers for remote clients.
The standalone agent plugin ships the [Home Assistant skill](skills/home-assistant/SKILL.md). Install the CLI packages
separately on the machines where you want to use the commands.

## Install the agent skill

In Claude Code:

```text
/plugin marketplace add Castrozan/home-assistant
/plugin install home-assistant@home-assistant
```

In Codex:

```sh
codex plugin marketplace add Castrozan/home-assistant
codex plugin add home-assistant@home-assistant
```

## Add the flake

Add the input to the flake that owns your machine configuration.

```nix
inputs.home-assistant.url = "github:Castrozan/home-assistant";
inputs.home-assistant.inputs.nixpkgs.follows = "nixpkgs";
```

Import `inputs.home-assistant.nixosModules.default` on the Home Assistant host. Enable Docker on that host and set
`homeAssistant.configDirectory` and `homeAssistant.pipDependenciesDirectory` to persistent directories.

Import `inputs.home-assistant.homeManagerModules.default` for the account that runs the local commands. Set
`homeAssistant.lightEntityIds` and `homeAssistant.airConditionerEntityId` to your entities. Set
`homeAssistant.tokenFile` to the runtime path of an existing API token file and
`homeAssistant.mideaConfigEntriesFile` to the runtime path of Home Assistant’s config entries. Provision the token
with your secret manager and pass its file path to the module.

Import `inputs.home-assistant.homeManagerModules.remote` on a client and set `homeAssistant.remoteSshHost` to
the SSH destination with the local commands installed. The remote module forwards `ha-light`, `ha-light-scene-cycle`,
and `ha-ac-toggle` to that destination.

## Check the installation

Run `ha-light status` to query the configured lights. Run `ha-ac status` on the service host to query the
air conditioner. Run either command without arguments for usage.

From the repository checkout, run the Nix checks and preview the standalone skill evals with
[agent-evals](https://github.com/Castrozan/agent-evals) installed.

```sh
nix flake check
AGENT_EVALS_CONFIG=__tests__/evals/config.yaml agent-evals run --seco
```
