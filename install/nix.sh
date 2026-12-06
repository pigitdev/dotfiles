set -eu
if [ -x /nix/var/nix/profiles/default/bin/nix ]; then
  exec /nix/var/nix/profiles/default/bin/nix --version
fi
if command -v nix >/dev/null 2>&1; then
  exec nix --version
fi
pigit_setup_installer=$(mktemp)
trap 'rm -f -- "$pigit_setup_installer"' EXIT HUP INT TERM
curl --fail --silent --show-error --location --proto '=https' --proto-redir '=https' \
  https://artifacts.nixos.org/nix-installer -o "$pigit_setup_installer"
sh "$pigit_setup_installer" install --no-confirm --enable-flakes \
  --extra-conf 'extra-substituters = https://cache.numtide.com' \
  --extra-conf 'extra-trusted-public-keys = niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g='
