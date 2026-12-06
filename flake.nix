# The home PiGit applies on a machine, with Home Manager, as the account
# that runs it:
#
#   nix run home-manager -- switch -b pigit-backup --impure --flake .#pigit
#
# --impure lets one configuration serve every account and system: home.nix
# reads USER and HOME, and this file the system it runs on.
{
  description = "The home PiGit applies on a machine.";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixpkgs-unstable";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    { nixpkgs, home-manager, ... }:
    let
      spec = builtins.fromTOML (builtins.readFile ./home/packages.toml);
      pkgs = import nixpkgs {
        system = builtins.currentSystem;
        # allowed by name only: Claude Code, and what home/packages.toml
        # lists as unfree
        config.allowUnfreePredicate =
          p: builtins.elem (nixpkgs.lib.getName p) ([ "claude-code" ] ++ (spec.unfree or [ ]));
      };
    in
    {
      homeConfigurations.pigit = home-manager.lib.homeManagerConfiguration {
        inherit pkgs;
        modules = [ ./home/home.nix ];
      };
    };
}
