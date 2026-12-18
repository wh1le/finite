{ cfg, mkIf }:
{ lib, ... }:
{
  config = mkIf cfg.enable {
    systemd.services.unbound.restartIfChanged = true;

    services.unbound = {
      enable = true;
      resolveLocalQueries = lib.mkDefault false;
      settings = {
        server = {
          interface = lib.unique [
            "127.0.0.1"
            cfg.unbound.address
          ];
          port = cfg.unbound.port;

          access-control = cfg.unbound.accessControl;

          # Performance
          num-threads = cfg.unbound.threads;
          msg-cache-slabs = 2;
          rrset-cache-slabs = 2;
          infra-cache-slabs = 2;
          key-cache-slabs = 2;

          # Cache sizes
          msg-cache-size = "${toString cfg.unbound.messageCacheSizeMiB}m";
          rrset-cache-size = "${toString cfg.unbound.rrsetCacheSizeMiB}m";

          # Resilience
          prefetch-key = true;
          serve-expired = cfg.unbound.serveExpired;
          serve-expired-ttl = cfg.unbound.serveExpiredTtl;

          # Connection handling
          outgoing-range = 4096;
          num-queries-per-thread = 2048;

          # Based on recommended settings in https://docs.pi-hole.net/guides/dns/unbound/#configure-unbound
          harden-glue = true;
          harden-dnssec-stripped = true;
          use-caps-for-id = false;
          prefetch = true;
          edns-buffer-size = 1232;

          harden-below-nxdomain = true;
          harden-referral-path = true;
          qname-minimisation = true;

          # Custom settings
          hide-identity = true;
          hide-version = true;

          so-sndbuf = 0;
          so-rcvbuf = 0;

          # Zero log
          verbosity = 0;

          log-queries = "no";
          log-replies = "no";
          log-servfail = "no";
          log-local-actions = "no";
        };

        forward-zone = [
          {
            name = ".";
            forward-addr = cfg.unbound.forwardAddresses;
            forward-tls-upstream = true;
          }
        ];
      };
    };
  };
}
