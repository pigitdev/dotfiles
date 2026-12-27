# The home PiGit applies on a machine, with Home Manager, as the account
# that runs it:
#
#   nix run home-manager -- switch -b pigit-backup --impure --flake .#pigit
#
# --impure lets one configuration serve every account and system: home.nix
# reads USER and HOME, and this file the system it runs on.
#
# homeConfigurations.bot is the same home for a team's bot on its server,
# with the programs in agents/bot.nix.
{
  description = "The home PiGit applies on a machine.";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixpkgs-unstable";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Claude Code and Codex for the bot, from where agents/index.sh installs
    # them. It keeps its own nixpkgs, so its cache has what it builds.
    llm-agents.url = "github:numtide/llm-agents.nix";
    # PiGit and Snout, as PiGit publishes them for servers
    pigit-x86_64-linux = {
      url = "https://releases.pigit.dev/pigit-server/0.3.0-eap.7-c467bb1c9/pigit-server-x86_64-linux.tar.xz";
      flake = false;
    };
  };

  outputs =
    inputs@{
      nixpkgs,
      home-manager,
      llm-agents,
      ...
    }:
    let
      spec = builtins.fromTOML (builtins.readFile ./home/packages.toml);
      system = builtins.currentSystem;
      pkgs = import nixpkgs {
        inherit system;
        # allowed by name only: what home/packages.toml lists as unfree
        config.allowUnfreePredicate = p: builtins.elem (nixpkgs.lib.getName p) (spec.unfree or [ ]);
      };
    in
    {
      homeConfigurations.pigit = home-manager.lib.homeManagerConfiguration {
        inherit pkgs;
        modules = [ ./home/home.nix ];
      };
      homeConfigurations.bot = home-manager.lib.homeManagerConfiguration {
        inherit pkgs;
        extraSpecialArgs = {
          agents = llm-agents.packages.${system};
          server =
            inputs."pigit-${system}" or (throw "PiGit publishes no server package for ${system} yet.");
        };
        modules = [
          ./home/home.nix
          ./agents/bot.nix
        ];
      };
    };
}
