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

See [module options](modules/options.nix) for listener ports, storage, and other settings. If you've already changed Pi-hole's ports, make sure your firewall matches.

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
