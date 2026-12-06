# pigit-env 1. Written by PiGit; reads packages.toml. Hand edits are kept.
{
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
  inputs.llm-agents.url = "github:numtide/llm-agents.nix";

  outputs = { nixpkgs, llm-agents, ... }:
    let
      spec = builtins.fromTOML (builtins.readFile ./packages.toml);
      lib = nixpkgs.lib;
      systems = [ "x86_64-linux" "aarch64-linux" "aarch64-darwin" ];
      forAll = f: lib.genAttrs systems (system: f system (import nixpkgs {
        inherit system;
        config.allowUnfreePredicate = p: builtins.elem (lib.getName p) (spec.unfree or [ ]);
      }));
      pick = set: names: map (n: lib.getAttrFromPath (lib.splitString "." n) set) names;
    in {
      devShells = forAll (system: pkgs: {
        default = pkgs.mkShell {
          packages = pick pkgs (spec.packages or [ ])
            ++ pick llm-agents.packages.${system} (spec.agents or [ ]);
          env = spec.vars or { };
        };
      });
    };
}
