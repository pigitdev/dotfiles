# Your home on a machine: a few tools, and each agent's instructions and
# skills from this repository's AGENTS.md and skills folder. The agents' CLIs
# come from agents/, so their packages are left out here; a fork that would
# rather install them here sets `package` and lists them under [home] agents
# in .pigit/dotfiles.toml.
{ pkgs, ... }:
{
  home.username = builtins.getEnv "USER";
  home.homeDirectory = builtins.getEnv "HOME";
  home.stateVersion = "26.11";
  programs.home-manager.enable = true;

  home.packages = with pkgs; [
    jq
    ripgrep
  ];

  # ~/.claude/CLAUDE.md and ~/.claude/skills/<name>/
  programs.claude-code = {
    enable = true;
    package = null;
    context = ../AGENTS.md;
    skills = ../skills;
  };

  # ~/.codex/AGENTS.md and ~/.codex/skills/<name>/
  programs.codex = {
    enable = true;
    package = null;
    context = ../AGENTS.md;
    skills = ../skills;
  };
}
