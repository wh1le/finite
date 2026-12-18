{ config, lib, ... }:
let
  cfg = config.services.finite;
  inherit (lib) mkIf;
in
{
  imports = [
    ./options.nix
    (lib.modules.importApply ./unbound.nix { inherit cfg mkIf; })
    (lib.modules.importApply ./pi-hole.nix { inherit cfg mkIf; })
  ];

  config = mkIf cfg.enable {
    virtualisation.podman.enable = true;
    virtualisation.oci-containers.backend = "podman";

    assertions = [
      {
        assertion =
          lib.length (
            lib.unique [
              cfg.piHole.dnsPort
              cfg.piHole.httpPort
              cfg.unbound.port
            ]
          ) == 3;
        message = "Finite: Pi-hole DNS, Pi-hole HTTP, and Unbound must use different ports.";
      }
    ];

    networking.firewall = mkIf cfg.openFirewall {
      allowedTCPPorts = [
        cfg.piHole.dnsPort
        cfg.piHole.httpPort
      ];
      allowedUDPPorts = [ cfg.piHole.dnsPort ];
    };
  };
}
