# PiGit dotfiles

The scripts and Nix files PiGit runs on your computers, kept in the open so
you can read them before they run.

PiGit is a Git client with an agent pane. When you add a machine to it, a
server you reach over ssh, PiGit can install Nix there, install an agent's
command-line tool, and build an environment for a workspace. Each of those
is one of the files below. PiGit carries its own copy of each file and runs
that copy; nothing is downloaded from this repository when you press a
button.

## What is here

| File | When PiGit runs it | What it does |
| --- | --- | --- |
| [`install/pigit.sh`](install/pigit.sh) | Never by itself. It is the installer at `https://pigit.dev/install.sh`, which you run. | Downloads PiGit's current build, checks it against its published SHA-256 and installs it under your home folder. |
| [`install/nix.sh`](install/nix.sh) | On a machine, when you press Install beside Nix. | Says the version of Nix already there, or runs nixos.org's installer with flakes on and numtide's cache trusted. `sudo` asks for its password in the terminal PiGit shows. |
| [`install/agent.sh`](install/agent.sh) | On a machine, when you press Install beside an agent it lacks. | Installs Claude Code, Codex or Pi into your own Nix profile there, from [numtide's llm-agents.nix](https://github.com/numtide/llm-agents.nix). |
| [`nix/environment/flake.nix`](nix/environment/flake.nix) | Written once into a workspace's `env` folder when you give the workspace an environment. | A dev shell with the packages, agents and variables that `packages.toml` lists. PiGit writes no other Nix code. |
| [`nix/environment/packages.toml`](nix/environment/packages.toml) | An example of the file beside that flake. | The only file PiGit edits for an environment. |

## How the scripts run

Each script runs as you, in your login shell on the machine, in a terminal
PiGit shows or on a line that says what is running. None of them is run as
root by PiGit; the Nix installer asks for `sudo` itself.

`install/agent.sh` reads two variables that PiGit sets before it:

| Variable | Value |
| --- | --- |
| `PIGIT_PACKAGE` | `claude-code`, `codex` or `pi` |
| `PIGIT_UNFREE` | `1` for a package whose licence is not free, which today is `claude-code` |

A package that is not free is allowed for that one command, with
`NIXPKGS_ALLOW_UNFREE=1` and `--impure`. Nothing else on the machine is
allowed by it.

The agent script passes `--accept-flake-config`, so Nix takes the cache
settings llm-agents.nix declares without asking six questions about them. An
account Nix does not trust is told the settings were left out, and builds
from source.

## What PiGit installs of itself on a machine

Connecting to a machine uploads PiGit's own executable over ssh, checks its
SHA-256 there before it is put in place, keeps it at `~/.local/bin/pigit`
and starts it as a systemd user service, `pigit-daemon.service`. That is
done by PiGit's own code and not by a script in this repository, because the
script carries the digest of the build it installs.

## Running one yourself

```sh
# Nix, as PiGit would install it
sh install/nix.sh

# Codex, into your Nix profile
PIGIT_PACKAGE=codex sh install/agent.sh

# Claude Code, whose licence is not free
PIGIT_PACKAGE=claude-code PIGIT_UNFREE=1 sh install/agent.sh
```

## Changes

A change to a script here is a change to what PiGit runs, so each one comes
with the PiGit release that carries it. Open an issue to report a problem
with a script.

## Licence

Apache 2.0, as [LICENSE](LICENSE) says. PiGit itself is under its own
licence; these files are free to copy into your own setup.
