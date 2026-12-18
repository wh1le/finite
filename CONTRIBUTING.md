# Contributing

## Getting Started

1. Fork the repository
2. Clone your fork
3. Create a branch for your changes from `dev`

## Making Changes

- Test your changes before submitting
- Keep commits focused and atomic
- Write clear commit messages

## Updating the Pi-hole image pin

Get the multi-architecture digest with `nix run nixpkgs#crane -- digest pihole/pihole:latest`. Update `imageDigest` in [`modules/pi-hole.nix`](modules/pi-hole.nix), temporarily set both `sha256` values to `lib.fakeHash`, and build the image for each architecture. Replace each placeholder with the hash Nix reports and verify both builds.

## Submitting a Pull Request

1. Push your branch to your fork
2. Open your PR against `dev`, not `main`
3. Describe what your changes do and why

## Reporting Issues

- Check existing issues first
- Include steps to reproduce
- Mention your hardware (Pi model) and NixOS version

## Questions

Open an issue or start a discussion.
