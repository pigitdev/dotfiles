# Runs once on a machine after PiGit first connects to it, as you, from this
# repository's folder there, and again whenever this file changes. Write what
# your machines need; it must be safe to run twice. PiGit's own sets up
# nothing, because Nix and the agents have steps of their own.
#
# For example:
#
#   command -v tmux >/dev/null || sudo apt-get install -y tmux
#   git config --global pull.rebase true
set -eu
