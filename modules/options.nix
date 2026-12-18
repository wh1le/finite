{ config, lib, ... }:
let
  inherit (lib)
    mkEnableOption
    mkOption
    types
    ;
in
{
  options.services.finite = {
    enable = mkEnableOption "the Finite Pi-hole and Unbound DNS stack";
    openFirewall = mkEnableOption "firewall ports for Pi-hole DNS and its HTTP dashboard";

    raspberryPi = {
      defaultLocale = mkOption {
        type = types.str;
        default = "en_US.UTF-8";
        example = "de_DE.UTF-8";
        description = "Default system locale for the standalone Raspberry Pi. This does not change the locale of hosts importing the DNS module.";
      };
      username = mkOption {
        type = types.str;
        example = "astronaut";
        description = "Login username for the standalone Raspberry Pi. Defaults to USERNAME from settings.nix and does not create an account on hosts importing the DNS module.";
      };
    };

    piHole = {
      dnsPort = mkOption {
        type = types.ints.between 1 65535;
        default = 53;
        description = "TCP and UDP port for Pi-hole DNS. Clients must explicitly support nonstandard DNS ports.";
      };
      httpPort = mkOption {
        type = types.addCheck (types.ints.between 1 65535) (port: port != 443);
        default = 80;
        description = "HTTP port for the Pi-hole dashboard.";
      };
      timeZone = mkOption {
        type = types.str;
        default = if config.time.timeZone == null then "UTC" else config.time.timeZone;
        defaultText = lib.literalExpression ''if config.time.timeZone == null then "UTC" else config.time.timeZone'';
        description = "Time zone for the Pi-hole container; defaults to the host time zone or UTC.";
      };

      dataDir = mkOption {
        type = types.addCheck (types.strMatching "/[A-Za-z0-9._-]+(/[A-Za-z0-9._-]+)*") (
          path: lib.all (part: part != "." && part != "..") (lib.splitString "/" path)
        );
        default = "/pi-hole/data";
        description = ''
          Absolute directory for persistent Pi-hole data. Use letters, digits,
          dots, underscores and hyphens in path components. Changing this does
          not migrate existing data.
        '';
      };

      cpuLimit = mkOption {
        type = types.addCheck types.number (value: value > 0);
        default = 0.5;
        description = "Podman CPU quota in cores; fractional values are supported.";
      };

      memoryLimitMiB = mkOption {
        type = types.ints.positive;
        default = 256;
        description = "Pi-hole container memory limit in MiB.";
      };

      bootstrapBlocklists = mkOption {
        type = types.bool;
        default = true;
        description = "Fetch blocklists once at startup. On DNS port 53 the container temporarily uses Cloudflare; on other ports it uses its existing resolver.";
      };

      queryLogging = mkOption {
        type = types.bool;
        default = false;
        description = "Log DNS queries in Pi-hole.";
      };

      privacyLevel = mkOption {
        type = types.ints.between 0 3;
        default = 3;
        description = "Pi-hole statistics privacy level: 0 shows all details, 3 is anonymous.";
      };

      rateLimit = {
        count = mkOption {
          type = types.ints.u32;
          default = 10000;
          description = "Queries allowed per client per rate-limit interval. Set to 0 to disable the limit.";
        };

        intervalSeconds = mkOption {
          type = types.ints.u32;
          default = 60;
          description = "Pi-hole rate-limit interval in seconds. Set to 0 to disable the limit.";
        };
      };
    };

    unbound = {
      address = mkOption {
        type = types.str;
        default = "127.0.0.1";
        description = "IPv4 address on the host that Unbound listens on and Pi-hole forwards to.";
      };
      port = mkOption {
        type = types.port;
        default = 5335;
        description = "Listening port for Unbound.";
      };
      accessControl = mkOption {
        type = types.listOf types.str;
        default = [ "127.0.0.1/32 allow" ];
        description = "Unbound access-control rules. Pi-hole clients do not need direct access to Unbound.";
      };
      forwardAddresses = mkOption {
        type = types.nonEmptyListOf types.str;
        default = [
          "9.9.9.10@853#dns10.quad9.net"
          "149.112.112.10@853#dns10.quad9.net"
        ];
        description = "Unbound DNS-over-TLS upstreams in IP@port#hostname format.";
      };
      threads = mkOption {
        type = types.ints.positive;
        default = 2;
        description = "Number of Unbound worker threads.";
      };
      messageCacheSizeMiB = mkOption {
        type = types.ints.positive;
        default = 32;
        description = "Unbound message cache size in MiB.";
      };
      rrsetCacheSizeMiB = mkOption {
        type = types.ints.positive;
        default = 64;
        description = "Unbound resource record set cache size in MiB.";
      };
      serveExpired = mkOption {
        type = types.bool;
        default = true;
        description = "Allow Unbound to answer with an expired cache entry.";
      };
      serveExpiredTtl = mkOption {
        type = types.ints.unsigned;
        default = 86400;
        description = "Maximum time in seconds after expiry that an answer can be served stale. Zero disables the age limit.";
      };
    };
  };
}
