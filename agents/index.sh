# Installs an agent's CLI into this account's Nix profile, from numtide's
# llm-agents.nix. PiGit runs this on a machine, in a login shell, when you
# press Install beside an agent the machine lacks.
#
#   PIGIT_ITEM    the CLI's package there: claude-code, codex or pi
#   PIGIT_UNFREE  1 when its licence is not free. Nix installs such a
#                 package only when allowed, and it is allowed for this one
#                 command, not for the machine.
#
# The flake's own settings, numtide's cache and its key, are accepted, so Nix
# asks nothing. An account Nix does not trust is told they were left out, and
# builds without the cache.
#
# Codex runs its commands in a bubblewrap sandbox. Ubuntu since 23.10 lets no
# ordinary program make the user namespace bubblewrap needs unless AppArmor
# allows it, and Ubuntu's own profile allows /usr/bin/bwrap alone. Where that
# restriction is on and the profile is not in place, Codex's install first
# puts bubblewrap and the profile there; sudo asks for its password.
set -eu
: "${PIGIT_ITEM:?PIGIT_ITEM names the package to install.}"
if [ "$PIGIT_ITEM" = codex ] \
  && [ "$(cat /proc/sys/kernel/apparmor_restrict_unprivileged_userns 2>/dev/null)" = 1 ] \
  && [ ! -e /etc/apparmor.d/bwrap-userns-restrict ]; then
  if command -v apt-get >/dev/null 2>&1; then
    sudo apt-get update
    sudo env DEBIAN_FRONTEND=noninteractive apt-get install -y \
      bubblewrap apparmor-profiles apparmor-utils
    sudo install -m 0644 /usr/share/apparmor/extra-profiles/bwrap-userns-restrict \
      /etc/apparmor.d/bwrap-userns-restrict
    sudo apparmor_parser -r /etc/apparmor.d/bwrap-userns-restrict
  else
    echo "Codex's sandbox needs AppArmor to allow bubblewrap here, and this machine has no apt-get to install it with; Codex is installed without it." >&2
  fi
fi
nix=/nix/var/nix/profiles/default/bin/nix
[ -x "$nix" ] || nix=nix
if [ "${PIGIT_UNFREE:-}" = 1 ]; then
  export NIXPKGS_ALLOW_UNFREE=1
  set -- --impure
else
  set --
fi
exec "$nix" --extra-experimental-features 'nix-command flakes' \
  profile install --accept-flake-config "$@" \
  "github:numtide/llm-agents.nix#$PIGIT_ITEM"
