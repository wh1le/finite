# Finite

[![CI](https://img.shields.io/github/actions/workflow/status/wh1le/finite/ci.yml?branch=main&label=CI)](https://github.com/wh1le/finite/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/wh1le/finite)](https://github.com/wh1le/finite/releases/latest)

Finite packages [Pi-hole](https://github.com/pi-hole/pi-hole) and [Unbound](https://github.com/NLnetLabs/unbound) for NixOS. Import the module on an existing host or build the standalone Raspberry Pi image.

## Existing NixOS host

Add Finite to your NixOS flake on `x86_64-linux` or `aarch64-linux`. The module uses your host’s Nixpkgs; Finite’s NixOS 26.11 pin is for the standalone Pi.

```nix
inputs.finite.url = "github:wh1le/finite";
inputs.finite.inputs.nixpkgs.follows = "nixpkgs";
```

Add `inputs.finite.nixosModules.default` (or `inputs.finite.nixosModules.finite`) to your host's `nixosSystem.modules`, then enable it in your host configuration:

```nix
services.finite = {
  enable = true;
  openFirewall = true; # Omit if you manage the firewall yourself.
};
```

Rebuild your host as usual. Finite uses the Podman OCI backend and leaves host DNS, networking, and users alone. Pi-hole needs ports **53 TCP/UDP** and **80 TCP** by default; check for conflicts with existing DNS or web services. Open these ports only to trusted networks. Unbound listens on `127.0.0.1:5335` by default.

### Module options

All options from [`modules/options.nix`](modules/options.nix) are shown below.
Put this in a NixOS module included in your flake's `nixosSystem.modules`, after
importing Finite. Values shown are module defaults unless noted; you only need
to specify the options you want to change.

```nix
services.finite = {
  enable = true; # Default: false. Enable Pi-hole and Unbound using Podman.
  openFirewall = true; # Default: false. Open the configured DNS (TCP/UDP) and HTTP (TCP) ports.

  piHole = {
    dnsPort = 53; # 1–65535. Nonstandard ports require client support.
    httpPort = 80; # 1–65535, except 443 (reserved for Pi-hole HTTPS).
    # DNS, HTTP and Unbound ports must all be different.
    # Default ports are not forced into Pi-hole's environment, preserving saved settings.
    # If you previously changed Pi-hole's ports, keep its settings and firewall in sync.

    timeZone = "UTC"; # Default: the host's time.timeZone, or UTC when unset.
    dataDir = "/pi-hole/data"; # Persistent etc-pihole/ and etc-dnsmasq.d/ volumes.
    # Absolute path; components allow letters, digits, dots, underscores and hyphens.
    # No spaces, trailing slash, or . / .. components. Changing it does not migrate data.

    cpuLimit = 0.5; # CPU cores; any positive number, including fractions.
    memoryLimitMiB = 256; # Container memory limit; positive integer in MiB.

    bootstrapBlocklists = true; # Finite's one-time blocklist download after startup.
    # On DNS port 53, temporarily uses Cloudflare, then restores the local resolver.
    # On other DNS ports, uses the container's existing resolver.
    # Disabling this does not disable Pi-hole's own first-boot database initialization.

    queryLogging = false; # Whether Pi-hole logs DNS queries.
    privacyLevel = 3; # 0–3: 0 shows all statistics details; 3 is anonymous.
    rateLimit = {
      count = 10000; # Queries per client per interval; 0 disables the limit.
      intervalSeconds = 60; # Interval in seconds; 0 disables the limit.
      # Both values are unsigned 32-bit integers (0–4294967295).
    };
  };

  unbound = {
    address = "127.0.0.1"; # Host IPv4 listener; Pi-hole forwards queries here.
    # Unbound also listens on 127.0.0.1 when a different address is configured.
    port = 5335; # 1–65535. Not opened by openFirewall; intended for Pi-hole only.
    accessControl = [ "127.0.0.1/32 allow" ]; # Unbound ACL rules, not firewall rules.
    # Pi-hole clients do not need direct access to Unbound.

    forwardAddresses = [ # Nonempty list: IP@port#TLS-hostname for DNS-over-TLS.
      "9.9.9.10@853#dns10.quad9.net"
      "149.112.112.10@853#dns10.quad9.net"
    ];

    threads = 2; # Positive integer: worker threads.
    messageCacheSizeMiB = 32; # Positive integer: message cache in MiB.
    rrsetCacheSizeMiB = 64; # Positive integer: resource-record-set cache in MiB.
    serveExpired = true; # Allow stale cached answers.
    serveExpiredTtl = 86400; # Nonnegative seconds after expiry; 0 removes the age limit.
  };

  # Standalone Raspberry Pi only; these do not change an importing host's users or locale.
  raspberryPi = {
    defaultLocale = "en_US.UTF-8"; # Standalone system locale.
    # username = "astronaut"; # No module default; standalone uses settings.nix USERNAME.
  };
};
```

The imported module leaves your host's DNS resolver, network configuration,
users, and locale alone. The standalone Pi applies additional settings from
`settings.nix`, including its Unbound address, upstreams, ACLs, port, and Pi-hole
time zone.

## Standalone Raspberry Pi

1. Clone this repo and edit [`settings.nix`](settings.nix). Set `SSH_PUBLIC_KEY` (required), `STATIC_IP`, and `ROUTER_IP` for your network.
2. Follow the [build prerequisites](doc/raspberry-pi.md#build) for ARM64, then run `make build_image`.
3. [Flash the SD card and boot](doc/raspberry-pi.md#flash-and-boot). Change the default local password after login.

The image is tested on a Raspberry Pi 3 Model B+. See the [Raspberry Pi guide](doc/raspberry-pi.md) for SSH, remote deployment, and updates.

## Use Pi-hole

Point your router's LAN DNS or an individual client at the Finite host's LAN IP. Verify from a client (replace the example address) and open `http://<finite-ip>/admin`:

```sh
nslookup example.com 192.168.50.2
```

On the Finite host, set the dashboard password interactively:

```sh
sudo podman exec -it pi-hole pihole setpassword
```

[Project deep dive](https://wh1le.com/finite) · [Contributing](CONTRIBUTING.md) · [MIT license](LICENSE)
