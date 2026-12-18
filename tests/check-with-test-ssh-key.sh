#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
# Include untracked source files, but not ignored build outputs or local caches.
git ls-files --cached --others --exclude-standard -z \
  | tar --null -T - -cf - | tar -xf - -C "$work"
# This key has no corresponding private key and is used only in the temporary copy.
sed -i 's|SSH_PUBLIC_KEY = ""|SSH_PUBLIC_KEY = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA test"|' "$work/settings.nix"
nix flake check "path:$work" -L "$@"
