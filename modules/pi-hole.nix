{ cfg, mkIf }:
{ lib, pkgs, ... }:

let
  # Keep the existing marker for deployments using the original data directory.
  postinitStamp =
    if cfg.piHole.dataDir == "/pi-hole/data" then
      "/var/lib/pi-hole-postinit.stamp"
    else
      "${cfg.piHole.dataDir}/.postinit.stamp";
in
{
  config = mkIf cfg.enable {
    systemd.services = {
      podman-pi-hole = {
        after = [ "unbound.service" ];
        requires = [ "unbound.service" ];
      };

      pi-hole-postinit = mkIf cfg.piHole.bootstrapBlocklists {
        description = "One-time post-init inside pi-hole container";
        after = [ "podman-pi-hole.service" ];
        requires = [ "podman-pi-hole.service" ];
        wantedBy = [ "multi-user.target" ];

        # run only once
        unitConfig.ConditionPathExists = "!${postinitStamp}";

        serviceConfig = {
          Type = "oneshot";
          ExecStart = "${pkgs.writeShellScript "pi-hole-postinit.sh" ''
            set -euo pipefail

            # wait until container is reachable
            while ! ${pkgs.podman}/bin/podman exec -i pi-hole true 2>/dev/null; do
              sleep 1
            done

            ${lib.optionalString (cfg.piHole.dnsPort == 53) ''
              # Bootstrap when Pi-hole is itself the container resolver.
              ${pkgs.podman}/bin/podman exec -i pi-hole sh -lc 'printf "nameserver 1.1.1.1\nnameserver 1.0.0.1\n" >/etc/resolv.conf'
            ''}
            ${pkgs.podman}/bin/podman exec -i pi-hole pihole -g
            ${lib.optionalString (cfg.piHole.dnsPort == 53) ''
              ${pkgs.podman}/bin/podman exec -i pi-hole sh -lc 'printf "nameserver 127.0.0.1\nnameserver ::1\noptions edns0 trust-ad\n" >/etc/resolv.conf'
            ''}
          ''}";
          ExecStartPost = [
            "${pkgs.coreutils}/bin/mkdir -p ${builtins.dirOf postinitStamp}"
            "${pkgs.coreutils}/bin/touch ${postinitStamp}"
          ];
        };
      };
    };

    systemd.tmpfiles.rules = [
      "d ${cfg.piHole.dataDir}/etc-pihole     0755 root root - -"
      "d ${cfg.piHole.dataDir}/etc-dnsmasq.d  0755 root root - -"
    ];

    virtualisation.oci-containers.containers.pi-hole = {
      image = "pihole/pihole:latest";
      imageFile = pkgs.dockerTools.pullImage {
        imageName = "pihole/pihole";
        imageDigest = "sha256:8ea95136e7c8c15b42d88eadf1a3875421aa1be30ad39e50f661188cc986fb27";
        finalImageName = "pihole/pihole";
        finalImageTag = "latest";
        os = "linux";

        inherit
          (
            {
              aarch64-linux = {
                arch = "arm64";
                sha256 = "sha256-30AFF0RIpIPdCSukDcJNIJaASFLHA1CbGY+rqPS2WQA=";
              };
              x86_64-linux = {
                arch = "amd64";
                sha256 = "sha256-1cUZJWNxqOApXiJXt7kLkM2AtseyHE4OoYygPv2Fe6g=";
              };
            }
            .${pkgs.stdenv.hostPlatform.system}
              or (throw "Finite has no pinned Pi-hole image for ${pkgs.stdenv.hostPlatform.system}")

          )
          arch
          sha256
          ;
      };
      autoStart = true;

      volumes = [
        "${cfg.piHole.dataDir}/etc-pihole:/etc/pihole"
        "${cfg.piHole.dataDir}/etc-dnsmasq.d:/etc/dnsmasq.d"
      ];

      environment = {
        TZ = cfg.piHole.timeZone;
        DNSMASQ_USER = "pihole";
        FTLCONF_dns_upstreams = "${cfg.unbound.address}#${toString cfg.unbound.port}";

        FTLCONF_dns_queryLogging = lib.boolToString cfg.piHole.queryLogging;
        FTLCONF_dns_rateLimit_count = toString cfg.piHole.rateLimit.count;
        FTLCONF_dns_rateLimit_interval = toString cfg.piHole.rateLimit.intervalSeconds;
        FTLCONF_misc_privacylevel = toString cfg.piHole.privacyLevel;
      }
      # Pi-hole treats environment settings as read-only; keep existing port settings at defaults.
      // lib.optionalAttrs (cfg.piHole.dnsPort != 53) {
        FTLCONF_dns_port = toString cfg.piHole.dnsPort;
      }
      // lib.optionalAttrs (cfg.piHole.httpPort != 80) {
        FTLCONF_webserver_port = "${toString cfg.piHole.httpPort}o,443os,[::]:${toString cfg.piHole.httpPort}o,[::]:443os";
      };

      extraOptions = [
        "--cap-add=NET_ADMIN"
        "--cpus=${builtins.toJSON cfg.piHole.cpuLimit}"
        "--memory=${toString cfg.piHole.memoryLimitMiB}m"
        "--network=host"
      ];
    };
  };
}
