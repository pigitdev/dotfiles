# The programs a team's bot runs on its server, added to the home everybody
# gets from home/home.nix. `sudo pigit-accounts bot setup` builds
# homeConfigurations.bot and switches the bot to it; flake.lock says which
# version of each. agents/index.sh installs an agent for a person instead.
#
# Setup looks for the five programs on the home's bin, and for the versions
# Mission Control shows in share/pigit-bot/versions.json.
{
  pkgs,
  lib,
  agents,
  server,
  ...
}:
let
  published = lib.importJSON "${server}/versions.json";
  # Both are built to run on any Linux, so they are placed as they are.
  pigit = pkgs.runCommandLocal "pigit-server-${published.pigit}" { } ''
    install -D -m 0755 -t $out/bin ${server}/bin/pigit ${server}/bin/pigit-snout
  '';
  versions = {
    git = lib.getVersion pkgs.gitMinimal;
    claude = lib.getVersion agents.claude-code;
    codex = lib.getVersion agents.codex;
    inherit (published) pigit snout;
  };
in
{
  # Root builds this for the bot's login, so it can't come from USER and HOME.
  home.username = lib.mkForce (builtins.getEnv "PIGIT_BOT_LOGIN");
  home.homeDirectory = lib.mkForce (builtins.getEnv "PIGIT_BOT_HOME");

  # A server has nobody to read manuals and no desktop to open files with.
  manual.manpages.enable = false;
  programs.man.enable = false;
  xdg.mime.enable = false;

  home.packages = [
    pkgs.gitMinimal
    agents.claude-code
    agents.codex
    pigit
    (pkgs.writeTextDir "share/pigit-bot/versions.json" (builtins.toJSON versions))
  ];
}
