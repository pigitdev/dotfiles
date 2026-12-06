# Your home on a machine: the packages home/packages.toml lists, and each
# agent's instructions and skills from this repository's AGENTS.md and skills
# folder. It never installs an agent's CLI: agents/ or a workspace's
# environment does, so `package` stays null.
{ pkgs, lib, ... }:
let
  spec = builtins.fromTOML (builtins.readFile ./packages.toml);
  # "python313Packages.black" names a nested attribute
  agents = [ "claude-code" "codex" "pi" ];
  pick = map (
    name:
    if builtins.elem name agents then
      throw "home/packages.toml names ${name}, an agent's CLI, which agents/ or a workspace's environment installs."
    else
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
