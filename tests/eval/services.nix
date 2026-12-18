{
  nixpkgs,
  pkgs,
  finite,
}:
let
  host =
    overrides:
    (nixpkgs.lib.nixosSystem {
      modules = [
        finite
        {
          nixpkgs.hostPlatform = pkgs.stdenv.hostPlatform.system;
          system.stateVersion = "26.11";
          networking = {
            hostName = "dns-server";
            useDHCP = true;
            nameservers = [ "192.0.2.1" ];
          };
        }
        overrides
      ];
    }).config;
  disabled = host { };
  defaults = host {
    services.finite = {
      enable = true;
      openFirewall = true;
    };
  };
  enabled = host {
    services.finite = {
      enable = true;
      openFirewall = true;
      raspberryPi = {
        defaultLocale = "de_DE.UTF-8";
        username = "finite-operator";
      };
      piHole = {
        dnsPort = 1053;
        httpPort = 8080;
        dataDir = "/var/lib/finite";
        cpuLimit = 1.25;
        memoryLimitMiB = 512;
        bootstrapBlocklists = false;
        queryLogging = true;
        privacyLevel = 1;
        rateLimit = {
          count = 2000;
          intervalSeconds = 30;
        };
      };
      unbound = {
        port = 5353;
        threads = 4;
        messageCacheSizeMiB = 64;
        rrsetCacheSizeMiB = 128;
        serveExpired = false;
        serveExpiredTtl = 3600;
      };
    };
  };
  defaultEnvironment = defaults.virtualisation.oci-containers.containers.pi-hole.environment;
  closed = host { services.finite.enable = true; };
  collision = host {
    services.finite = {
      enable = true;
      piHole.httpPort = 53;
    };
  };
  piHole = enabled.virtualisation.oci-containers.containers.pi-hole;
  server = enabled.services.unbound.settings.server;
in
assert !disabled.services.unbound.enable;
assert closed.networking.firewall.allowedTCPPorts == [ ];
assert closed.networking.firewall.allowedUDPPorts == [ ];
assert builtins.any (
  entry: !entry.assertion && builtins.match "Finite:.*" entry.message != null
) collision.assertions;
assert defaults.virtualisation.oci-containers.containers.pi-hole.environment.TZ == "UTC";
assert
  (host {
    time.timeZone = "Europe/Berlin";
    services.finite.enable = true;
  }).virtualisation.oci-containers.containers.pi-hole.environment.TZ == "Europe/Berlin";
assert !disabled.virtualisation.podman.enable;
assert !(disabled.virtualisation.oci-containers.containers ? pi-hole);
assert enabled.networking.hostName == "dns-server";
assert enabled.i18n.defaultLocale == "en_US.UTF-8";
assert !(enabled.users.users ? finite-operator);
assert enabled.networking.useDHCP;
assert enabled.networking.nameservers == [ "192.0.2.1" ];
assert enabled.services.unbound.enable && !enabled.services.unbound.resolveLocalQueries;
assert server.interface == [ "127.0.0.1" ];
assert server.port == 5353;
assert
  server.num-threads == 4 && server.msg-cache-size == "64m" && server.rrset-cache-size == "128m";
assert !server.serve-expired && server.serve-expired-ttl == 3600;
assert builtins.elem "/var/lib/finite/etc-pihole:/etc/pihole" piHole.volumes;
assert builtins.elem "d /var/lib/finite/etc-pihole     0755 root root - -"
  enabled.systemd.tmpfiles.rules;
assert
  builtins.elem "--cpus=1.25" piHole.extraOptions
  && builtins.elem "--memory=512m" piHole.extraOptions;
assert !(enabled.systemd.services ? pi-hole-postinit);
assert
  defaults.systemd.services.pi-hole-postinit.unitConfig.ConditionPathExists
  == "!/var/lib/pi-hole-postinit.stamp";
assert !(defaultEnvironment ? FTLCONF_dns_port);
assert !(defaultEnvironment ? FTLCONF_webserver_port);
assert piHole.environment.FTLCONF_dns_port == "1053";
assert piHole.environment.FTLCONF_webserver_port == "8080o,443os,[::]:8080o,[::]:443os";
assert piHole.environment.FTLCONF_dns_upstreams == "127.0.0.1#5353";
assert piHole.environment.FTLCONF_dns_queryLogging == "true";
assert piHole.environment.FTLCONF_misc_privacylevel == "1";
assert piHole.environment.FTLCONF_dns_rateLimit_count == "2000";
assert piHole.environment.FTLCONF_dns_rateLimit_interval == "30";
assert piHole.imageFile != null;
assert enabled.virtualisation.oci-containers.backend == "podman";
assert
  defaults.networking.firewall.allowedTCPPorts == [
    53
    80
  ];
assert defaults.networking.firewall.allowedUDPPorts == [ 53 ];
assert
  enabled.networking.firewall.allowedTCPPorts == [
    1053
    8080
  ];
assert enabled.networking.firewall.allowedUDPPorts == [ 1053 ];
pkgs.runCommand "finite-module-check" { } "touch $out"
