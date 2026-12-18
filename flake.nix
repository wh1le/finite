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
      forAllSystems = nixpkgs.lib.genAttrs [
        "x86_64-linux"
        "aarch64-linux"
      ];
    in
    {
      nixosModules = {
        finite = import ./modules;
        default = self.nixosModules.finite;
      };

      checks = forAllSystems (
        system:
        import ./tests {
          inherit nixpkgs;
          pkgs = nixpkgs.legacyPackages.${system};
          finite = self.nixosModules.default;
        }
      );

      devShells = forAllSystems (system: {
        tests = nixpkgs.legacyPackages.${system}.mkShell {
          packages = with nixpkgs.legacyPackages.${system}; [
            gnumake
            nixfmt
            statix
            deadnix
          ];
        };
      });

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
