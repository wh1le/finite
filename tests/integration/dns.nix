{ finite }:
{
  name = "finite-dns";

  nodes = {
    server =
      {
        config,
        lib,
        pkgs,
        ...
      }:
      {
        imports = [ finite ];
        services.finite = {
          enable = true;
          openFirewall = true;
          # The VM has no Internet; use a deterministic local record instead of public DNS.
          piHole.bootstrapBlocklists = false;
        };
        services.unbound.settings.server = {
          local-zone = [ ''"finite.test." static'' ];
          local-data = [
            ''"answer.finite.test. IN A 192.0.2.42"''
            ''"blocked.finite.test. IN A 192.0.2.43"''
          ];
        };
        # Seed an empty gravity database using the image's own schema, without downloads.
        systemd.services.podman-pi-hole.preStart = lib.mkAfter ''
          if [ ! -f /pi-hole/data/etc-pihole/gravity.db ]; then
            ${pkgs.podman}/bin/podman load -i ${config.virtualisation.oci-containers.containers.pi-hole.imageFile}
            ${pkgs.podman}/bin/podman run --rm --network=none --entrypoint /bin/sh \
              -v /pi-hole/data/etc-pihole:/etc/pihole docker.io/pihole/pihole:latest \
              -c 'pihole-FTL sqlite3 /etc/pihole/gravity.db < /etc/.pihole/advanced/Templates/gravity.db.sql
                pihole-FTL sqlite3 /etc/pihole/gravity.db "INSERT INTO domainlist (type, domain, enabled) VALUES (1, '"'"'blocked.finite.test'"'"', 1);"'
          fi
        '';
        virtualisation.memorySize = 2048;
      };
    client = { pkgs, ... }: {
      environment.systemPackages = [
        pkgs.dig
        pkgs.curl
      ];
    };
  };

  testScript = ''
    start_all()
    server.wait_for_unit("unbound.service")
    server.wait_for_unit("podman-pi-hole.service")
    server.wait_for_open_port(53)
    server.wait_for_open_port(80)
    client.wait_for_unit("multi-user.target")

    # Queries originate outside the server, exercising the firewall and both resolvers.
    client.wait_until_succeeds("dig @server answer.finite.test A +short | grep -Fx 192.0.2.42")
    client.succeed("dig +tcp @server answer.finite.test A +short | grep -Fx 192.0.2.42")
    client.succeed("dig @server missing.finite.test A +noall +comments | grep 'status: NXDOMAIN'")
    client.succeed("dig @server blocked.finite.test A +short | grep -Fx 0.0.0.0")
    client.wait_until_succeeds("curl --fail --location http://server/admin/ >/dev/null")

    # Restarting the stack must retain a working resolver.
    server.succeed("systemctl restart unbound.service podman-pi-hole.service")
    client.wait_until_succeeds("dig @server answer.finite.test A +short | grep -Fx 192.0.2.42")
    client.succeed("dig @server blocked.finite.test A +short | grep -Fx 0.0.0.0")
  '';
}
