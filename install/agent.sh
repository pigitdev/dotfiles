# Installs an agent's CLI into this account's Nix profile, from numtide's
# llm-agents.nix. PiGit runs this on a machine, in a login shell, when you
# press Install beside an agent the machine lacks.
#
#   PIGIT_PACKAGE  the CLI's package there: claude-code, codex or pi
#   PIGIT_UNFREE   1 when its licence is not free. Nix installs such a
#                  package only when allowed, and it is allowed for this one
#                  command, not for the machine.
#
# The flake's own settings, numtide's cache and its key, are accepted, so Nix
# asks nothing. An account Nix does not trust is told they were left out, and
# builds without the cache.
set -eu
: "${PIGIT_PACKAGE:?PIGIT_PACKAGE names the package to install.}"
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
  "github:numtide/llm-agents.nix#$PIGIT_PACKAGE"
