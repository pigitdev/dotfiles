# Your home on a machine: the packages home/packages.toml lists, and each
# agent's instructions and skills from this repository's AGENTS.md and skills
# folder. The agents' CLIs come from agents/, so their packages are left out
# here; a fork that would rather install them here sets `package` and lists
# them under [home] agents in .pigit/dotfiles.toml.
{ pkgs, lib, ... }:
let
  spec = builtins.fromTOML (builtins.readFile ./packages.toml);
  # "python313Packages.black" names a nested attribute
  pick = map (
    name:
    lib.attrByPath (lib.splitString "." name)
      (throw "home/packages.toml names ${name}, which nixpkgs does not have.")
      pkgs
  );
in
{
  home.username = builtins.getEnv "USER";
  home.homeDirectory = builtins.getEnv "HOME";
  home.stateVersion = "26.11";
  programs.home-manager.enable = true;

  home.packages = pick (spec.packages or [ ]);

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
