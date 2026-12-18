# Standalone Raspberry Pi

Tested on a Raspberry Pi 3 Model B+. You'll need an 8 GB or larger SD card, a suitable power supply, and Ethernet.

## Build

[Install Nix](install-nix.md) if needed. In [`settings.nix`](../settings.nix), set `SSH_PUBLIC_KEY`, `STATIC_IP`, and `ROUTER_IP`. Choose an unused static address on your router's subnet. SSH password login is disabled; the public key is required to build the image.

The image targets `aarch64-linux`. On an x86-64 NixOS builder, add this and rebuild the builder first:

```nix
boot.binfmt.emulatedSystems = [ "aarch64-linux" ];
```

On Debian or Ubuntu, install `qemu-user-static` and `binfmt-support`. On Arch Linux, install `qemu-user-static` and `qemu-user-static-binfmt`.

From the repository root:

```sh
make build_image
```

## Flash and boot

Write the `.img` file under `result/sd-image/` to the SD card with an image writer, or use `dd` on Linux. Use `lsblk -o NAME,SIZE,MODEL,TRAN,MOUNTPOINTS` to identify the card and unmount its partitions before writing.

**Flashing erases the entire target disk.** Replace `IMAGE.img` and `/dev/sdX` below. Use the SD card's whole device, not a partition, and double-check that it isn't your system disk.

```sh
sudo dd if=result/sd-image/IMAGE.img of=/dev/sdX bs=4M status=progress conv=fsync
```

Boot the Pi with Ethernet connected. Log in using the SSH key and the username, port, and address from `settings.nix` (defaults shown):

```sh
ssh -p 1234 astronaut@192.168.50.2
passwd
```

The default local password is `hackme`. Change it after login. Then [set up Pi-hole for your clients](../README.md#use-pi-hole).

## Deploy updates

From the repository root on your build machine, build and deploy to the running Pi. If `SSH_PUBLIC_KEY` is empty, the Make targets use `~/.ssh/id_rsa.pub`. Make sure that's the key you already use to log in to the Pi; otherwise, set `SSH_PUBLIC_KEY` explicitly. Substitute your username and Pi address:

```sh
make deploy_to_pi PI_USER=astronaut PI_HOST=192.168.50.2
```

This target uses SSH port `1234`. If you changed `SSH_PORT`, use `nixos-rebuild` with the matching port:

```sh
NIX_SSHOPTS='-p 2222' nixos-rebuild switch --flake path:.#finite \
  --target-host astronaut@192.168.50.2 --sudo --ask-sudo-password
```

To update Finite, pull a newer revision and redeploy. If you maintain your own lock file, run `nix flake update` separately to update dependencies. Leave `STATE_VERSION` unchanged on an existing installation. Rebuilding retains Pi-hole data at `/pi-hole/data`; reflashing the card does not.

To return to the previous system generation, run `sudo nixos-rebuild switch --rollback` on the Pi. This does not roll back Pi-hole data.
