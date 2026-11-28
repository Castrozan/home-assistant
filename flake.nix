{
  description = "Home Assistant service and command-line tools";

  inputs.nixpkgs.url = "github:nixos/nixpkgs/nixos-26.05";

  outputs = { self, nixpkgs }: {
    skill = ./skills/home-assistant;
    nixosModules.default = import ./home-assistant-nixos.nix;
    homeManagerModules = {
      default = import ./home-assistant-home-manager.nix;
      remote = import ./home-assistant-remote-home-manager.nix;
    };

    checks = nixpkgs.lib.genAttrs [ "x86_64-linux" "aarch64-darwin" ] (
      system:
      import ./__tests__/checks.nix {
        inherit nixpkgs system;
        inherit (self) nixosModules homeManagerModules;
      }
    );
  };
}
