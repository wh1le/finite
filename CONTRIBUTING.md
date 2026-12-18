# Contributing

## Getting Started

1. Fork the repository
2. Clone your fork
3. Create a branch for your changes from `dev`

## Making Changes

- Test your changes before submitting
- Keep commits focused and atomic
- Write clear commit messages

## Tests

```sh
nix develop .#tests
make tests
```

`make tests` runs `nix flake check -L` against a temporary source copy with a
throwaway SSH public key when `settings.nix` has none. It never changes your
settings or weakens the standalone Pi's deployment assertion. The copy includes
untracked, non-ignored files so new tests can run before staging them.

With your SSH public key configured, you can also run `nix flake check -L`
directly (stage new files first so the Git flake includes them).

Every check is a derivation under `checks.<system>` for `x86_64-linux` and
`aarch64-linux`:

| Check | Coverage |
| --- | --- |
| `unit` | Native `lib.debug.runTests`: real module option types and validation boundaries |
| `eval` | NixOS module defaults, overrides, disabled mode, host isolation, firewall and port assertions |
| `build` | Shell syntax and the existing network-mocked NVD downloader regression test |
| `dns` | Two NixOS VMs: real Pi-hole/Unbound, UDP/TCP queries through the firewall, HTTP dashboard and service restart |

Useful commands:

```sh
# Evaluate both architectures without building (also works without a configured key).
bash tests/check-with-test-ssh-key.sh --no-build --all-systems
# Continue running independent checks after a failure.
bash tests/check-with-test-ssh-key.sh --keep-going
# Build one check; this bypasses the standalone Pi configuration.
nix build .#checks.x86_64-linux.unit -L
nix build .#checks.x86_64-linux.dns -L
```

The VM test needs a Linux builder with KVM (`/dev/kvm`) and about 4 GiB of RAM.
Its build downloads the pinned container image; the running VMs need no Internet
and query a deterministic `.test` record. CI evaluates both architectures and
builds/runs all x86_64 checks. Run ARM checks on a native ARM Linux builder.
Add unit cases under `tests/unit/`, module evaluations under `tests/eval/`,
build checks under `tests/build/`, and VM scenarios under `tests/integration/`;
register them in `tests/default.nix`.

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
