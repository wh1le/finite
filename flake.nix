{
  description = "Finite: Pi-hole and Unbound for NixOS, with a standalone Raspberry Pi image";

  inputs = {
    nixpkgs = {
      url = "github:NixOS/nixpkgs/nixos-26.11";
    };

    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  nixConfig = {
    extra-experimental-features = [
      "nix-command"
      "flakes"
    ];
  };

  outputs =
    {
      self,
      nixpkgs,
      home-manager,
    }:
    let
      settings = import ./settings.nix;
    in
    {
      nixosModules = {
        finite = import ./modules;
        default = self.nixosModules.finite;
      };

      checks.x86_64-linux.module = import ./tests/module.nix {
        inherit nixpkgs;
        finite = self.nixosModules.default;
      };

      nixosConfigurations = {
        finite = nixpkgs.lib.nixosSystem {
          system = settings.SYSTEM;
          modules = [
            self.nixosModules.finite
            ./modules/hosts/raspberry-pi.nix
            home-manager.nixosModules.home-manager
          ];
          specialArgs = {
            inherit settings;
          };
        };
      };
    };
}
