# PiGit dotfiles

What PiGit runs on a computer you add to it, kept in the open so you can read
it before it runs, and fork it to make your own.

PiGit is a Git client with an agent pane. When you add a machine to it, a
server you reach over ssh, PiGit can install Nix there, install an agent's
command-line tool, and set up the home your agents work in. Each of those is
a folder here. This repository is what PiGit uses when you choose no dotfiles
of your own; [SPEC.md](SPEC.md) is the format, for a fork.

## What is here

| Path | When PiGit runs it | What it does |
| --- | --- | --- |
| [`nix/index.sh`](nix/index.sh) | You press Install beside Nix. | Says the version of Nix already there, or runs nixos.org's installer with flakes on and numtide's cache trusted. `sudo` asks for its password in the terminal PiGit shows. |
| [`agents/index.sh`](agents/index.sh) | You press Install beside an agent the machine lacks. | Installs Claude Code, Codex or Pi into your own Nix profile, from [numtide's llm-agents.nix](https://github.com/numtide/llm-agents.nix). For Codex on Ubuntu 23.10 or later, where AppArmor holds back the user namespaces its sandbox needs, it first installs bubblewrap and Ubuntu's `bwrap-userns-restrict` profile with `sudo`. |
| [`agents/bot.nix`](agents/bot.nix) | You run `sudo pigit-accounts bot setup` on a team's server, and a few times a day after that. | Adds Git, Claude Code, Codex, PiGit and Snout to the home, for the team's bot. `flake.lock` says which version of each. |
| [`setup/index.sh`](setup/index.sh) | Once, after PiGit first connects to a machine. | Nothing, here. A fork writes what its machines need. |
| [`flake.nix`](flake.nix), [`home/home.nix`](home/home.nix) | After setup. | A [Home Manager](https://github.com/nix-community/home-manager) home: your packages, and each agent's instructions and skills. |
| [`home/packages.toml`](home/packages.toml) | Read by the home. | Packages for you alone, on every machine you add, in every workspace's sessions. |
| [`AGENTS.md`](AGENTS.md) | Read by the home. | Becomes `~/.claude/CLAUDE.md` and `~/.codex/AGENTS.md`. |
| [`skills/`](skills) | Read by the home. | Each folder becomes a skill in `~/.claude/skills/` and `~/.codex/skills/`. |
| [`nix/environment/packages.toml`](nix/environment/packages.toml) | Copied once into a workspace's `env/packages.toml` when you give a workspace an environment. | What everyone in that workspace starts with. The workspace's file is changed after that, not this one. |
| [`.pigit/dotfiles.toml`](.pigit/dotfiles.toml) | Read by PiGit. | Names these dotfiles and says what they build on. |
| [`pigit/install.sh`](pigit/install.sh) | Never by PiGit. It is the installer at `https://pigit.dev/install.sh`, which you run. | Downloads PiGit's current build, checks it against its published SHA-256 and installs it under your home folder. |

## How they run

Each script runs as you, in your login shell on the machine, from this
repository's folder there. PiGit runs none of them as root; the Nix installer,
and Codex's install where Ubuntu's AppArmor needs a profile for its sandbox,
ask for `sudo` themselves.

PiGit sets these before a script runs:

| Variable | Value |
| --- | --- |
| `PIGIT_STEP` | `nix`, `setup` or `agent` |
| `PIGIT_ITEM` | For an agent, `claude-code`, `codex` or `pi` |
| `PIGIT_UNFREE` | `1` for an agent whose licence is not free, which today is `claude-code` |

A package that is not free is allowed for that one command, with
`NIXPKGS_ALLOW_UNFREE=1` and `--impure`. Nothing else on the machine is
allowed by it. The agent script passes `--accept-flake-config`, so Nix takes
the cache settings llm-agents.nix declares without asking about them; an
account Nix does not trust is told they were left out, and builds from
source.

The home is applied with Home Manager, as you:

```sh
nix run home-manager -- switch -b pigit-backup --impure --flake .#pigit
```

A file already in your home that Home Manager did not write is moved aside
to `<file>.pigit-backup`, never overwritten. Each apply is a generation you
can go back to.

## Making your own

Fork this repository, or start an empty one with a `.pigit/dotfiles.toml`,
and change what you want. A folder you leave out comes from the repository
yours extends, and in the end from this one. Some examples:

- Your agents' instructions: edit `AGENTS.md`.
- A skill: add `skills/<name>/SKILL.md`.
- Packages for yourself, on every machine: add them to `home/packages.toml`.
  They never change a workspace, so no one else gets them.
- Packages a new workspace starts with, for everyone in it: edit
  `nix/environment/packages.toml`.
- One agent installed your way: add `agents/claude-code.sh`; the others keep
  `agents/index.sh`.
- Your organisation's base: keep its repository, and point yours at it with
  `extends` in `.pigit/dotfiles.toml`.

PiGit reads your dotfiles only from the repository or folder you choose in
its Preferences, at one commit, and never from a project you open. A newer
commit is shown to you with what changed, not taken.

## Running one yourself

```sh
sh nix/index.sh
PIGIT_ITEM=codex sh agents/index.sh
PIGIT_ITEM=claude-code PIGIT_UNFREE=1 sh agents/index.sh
```

## What PiGit installs of itself on a machine

Connecting to a machine uploads PiGit's own executable over ssh, checks its
SHA-256 there before it is put in place, keeps it at `~/.local/bin/pigit`
and starts it as a systemd user service, `pigit-daemon.service`. That is done
by PiGit's own code and not by a script here, because the script carries the
digest of the build it installs.

## Status

PiGit carries its own copy of `nix/index.sh` and `agents/index.sh` and runs
that copy; nothing is downloaded from here when you press Install. The setup
step, the home and choosing your own dotfiles are proposed in
[SPEC.md](SPEC.md) and not yet in a release.

## Licence

Apache 2.0, as [LICENSE](LICENSE) says. PiGit itself is under its own
licence; these files are free to copy into your own setup.
