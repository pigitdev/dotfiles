# PiGit dotfiles, format 1

Proposal. A dotfiles repository is what PiGit runs on a machine you add: the
Nix install, the agent installs, a setup of your own, and the home your
agents work in, with their instructions, skills and tools. pigitdev/dotfiles
is the one PiGit uses when you choose none. You fork it, or start from
nothing, and change what you want; an organisation keeps one for its people,
and a person keeps theirs on top.

The home is a [Home Manager](https://github.com/nix-community/home-manager)
configuration. Home Manager already places files without clobbering what it
did not write, keeps generations to go back to, and has modules for Claude
Code and Codex, so PiGit adds no file-placing of its own.

## The folder

```
dotfiles/
├── .pigit/
│   └── dotfiles.toml        what this repository is and what it builds on
├── setup/
│   └── index.sh             once, when a machine is added
├── nix/
│   ├── index.sh             installs Nix, when you press Install beside it
│   └── environment/         the flake a workspace's environment starts from
│       ├── flake.nix
│       └── packages.toml
├── agents/
│   ├── index.sh             installs any agent's CLI
│   └── claude-code.sh       installs one agent, instead of index.sh
├── home/
│   ├── flake.nix            a Home Manager configuration named pigit
│   ├── flake.lock
│   └── home.nix             packages, git, the agents' settings
├── skills/
│   └── review-pr/
│       └── SKILL.md         read by home.nix for each agent
├── AGENTS.md                read by home.nix as each agent's instructions
└── README.md
```

Every folder is optional. What a repository leaves out comes from the one it
builds on (§3), and in the end from pigitdev/dotfiles. A person who knows no
Nix changes `skills/`, `AGENTS.md` and the scripts; `home.nix` is there for
whoever wants more.

## 1. Which script runs

A step is a folder. When PiGit runs a step for an item, it runs the first of:

1. `<folder>/<item>.sh`: `agents/codex.sh` for Codex.
2. `<folder>/index.sh`: `agents/index.sh` for any agent.
3. The same, in the repository this one builds on.

A step with no item, setup and nix, has only `index.sh`. The item names are
fixed by PiGit: `claude-code`, `codex` and `pi` for agents.

| Step | Folder | Runs | Item |
| --- | --- | --- | --- |
| Nix | `nix/` | You press Install beside Nix | none |
| Setup | `setup/` | Once, after PiGit first connects to a machine; again when the script changed | none |
| Home | `home/` | After setup, and when the repository's commit changed | none: Home Manager, not a script |
| Agent | `agents/` | You press Install beside an agent the machine lacks, and the home does not provide it | the agent's package |

## 2. How a script runs

- As you, in your login shell on the machine, from the repository's root on
  the machine. Never as root by PiGit; a script that needs root asks `sudo`
  itself, and then runs in a terminal so it can ask.
- With these variables:

  | Variable | Value |
  | --- | --- |
  | `PIGIT_STEP` | `nix`, `setup` or `agent` |
  | `PIGIT_ITEM` | The item, for an agent `claude-code`, `codex` or `pi`; empty otherwise |
  | `PIGIT_UNFREE` | `1` when the agent's licence is not free, else `0` |
  | `PIGIT_MACHINE` | The machine's name in PiGit |
  | `PIGIT_DOTFILES` | The repository's folder on the machine |
  | `PIGIT_VERSION` | The version of PiGit running there |

  `PIGIT_PACKAGE`, which install/agent.sh reads today, stays as a second name
  for `PIGIT_ITEM` in format 1.
- Exit 0 is done. Any other exit is a failure, and the step's line keeps the
  script's last line as its reason.
- Run again safely. PiGit runs setup again when its text changed, so a script
  checks before it installs.
- Stdin is a terminal only for a step marked `interactive` (§3); otherwise it
  is empty, and a script that asks a question fails at once instead of
  waiting.

## 3. `.pigit/dotfiles.toml`

```toml
format = 1
name = "Kofi's machines"
description = "Nix, Codex and my review skill."

# Folders this repository leaves out come from this one, pinned to a commit.
# Unset means pigitdev/dotfiles.
extends = "github:acme/dotfiles@8c1e0f2"

[setup]
interactive = true          # it runs sudo, so it gets a terminal

[home]
agents = ["claude-code", "codex"]   # the agents home.nix installs itself
```

| Key | Type | Rule |
| --- | --- | --- |
| `format` | integer | `1`. PiGit refuses a higher format: "These dotfiles were written for a newer PiGit." |
| `name`, `description` | string | Shown in Preferences. At most 80 and 400 characters |
| `extends` | string | `github:owner/repo@commit`, or a Git URL with `@commit`. A commit, never a branch. At most four repositories in a chain |
| `[setup] interactive` | bool | The setup script gets a terminal. Default false |
| `[nix] interactive` | bool | Default true: the Nix installer asks for sudo |
| `[home] agents` | array | Agents the home installs, from `claude-code`, `codex`, `pi`. For these, Install applies the home instead of running `agents/`, so one package is never in the profile twice |

The file is optional. A repository with none is format 1, extends
pigitdev/dotfiles, and uses each folder's defaults.

## 4. The home

`home/` is a standalone Home Manager flake with one configuration,
`homeConfigurations.pigit`. PiGit applies it as you, with no root:

```sh
nix run home-manager/<pinned commit> -- switch -b pigit-backup --impure \
  --flake "$PIGIT_DOTFILES/home#pigit"
```

- `--impure` lets one configuration serve every account: `home.nix` reads
  `USER` and `HOME` from the environment rather than naming a person.
- Home Manager links what it manages into the home from the Nix store. A file
  already there that it did not write stops it with "Existing file … would be
  clobbered", unless `-b` is given; PiGit passes `-b pigit-backup`, so such a
  file is moved aside to `<file>.pigit-backup` and the step's line names it.
- Each apply is a generation. Undo on the step's line goes back to the one
  before.
- `flake.lock` pins nixpkgs and Home Manager, so every machine gets the same
  home from the same commit.

The template's `home.nix` points both agents at the repository's own files:

```nix
{ config, pkgs, lib, ... }:
let
  user = builtins.getEnv "USER";
in {
  home.username = user;
  home.homeDirectory = builtins.getEnv "HOME";
  home.stateVersion = "26.11";
  programs.home-manager.enable = true;

  home.packages = with pkgs; [ git ripgrep jq gh ];

  programs.claude-code = {
    enable = true;
    context = ../AGENTS.md;          # ~/.claude/CLAUDE.md
    skills = ../skills;              # ~/.claude/skills/<name>/
    mutableSettings = true;          # Claude Code still writes its own settings
  };
  programs.codex = {
    enable = true;
    context = ../AGENTS.md;          # ~/.codex/AGENTS.md
    skills = ../skills;              # ~/.codex/skills/<name>/
    mutableSettings = true;
  };
}
```

`claude-code` is not free, so `flake.nix` builds `pkgs` with
`config.allowUnfreePredicate` naming it, instead of the template's
`legacyPackages`. `mutableSettings` merges the declared settings into a
writable `settings.json`; without it the file is a read-only link, and a
choice made inside the agent cannot be saved.

## 5. Where it comes from, and how it reaches a machine

- You choose it once, in Preferences: a repository link, which PiGit reads at
  one commit, or a folder on this computer. Neither is ever read from a
  project, so a repository you open cannot change what runs on your
  machines.
- PiGit reads the files at home, where your Git sign-in is, and sends the
  tree to the machine over the link it already has, into
  `~/.local/share/pigit/dotfiles/<commit>/`. The machine needs no Git and no
  access to a private repository. Home Manager then fetches what `flake.lock`
  names, from nixpkgs and its caches.
- A newer commit is said, not taken: Preferences shows it with what changed,
  and you choose to use it.
- Each step's line names the file it runs (`acme/dotfiles · setup/index.sh`)
  and can show its text before it runs.

## 6. In PiGit

- Preferences, Devices: one row for the dotfiles, with the repository and its
  commit, or the folder, and under it the file each step resolves to, from
  this repository or the one it extends. Open shows a file in a tab; for a
  folder on this computer it is editable there.
- The moving line on a machine adds "Running your setup" and "Applying your
  home", each with its file's path and Show script; a home that moved files
  aside says which.
- An organisation shares its repository's link; a person's own extends it.
- PiGit carries its own copy of pigitdev/dotfiles at the commit it was
  released with, so setting up a machine never waits on GitHub for it.

## 7. Open

- PiGit writes its own files for a session on a machine, such as the tools a
  thread gives its agent. Before format 1 is fixed, check that none of them
  is a file `programs.claude-code` or `programs.codex` keeps read-only.
- A first apply downloads nixpkgs and builds the home; how long that takes
  on a small server is to be measured.
- `extends` for `home/`: Home Manager composes modules, so a person's
  `home.nix` could import the organisation's instead of replacing it. Format
  1 replaces the folder whole; importing is for later.

## 8. Not in format 1

- Running a step on a schedule, or on every connect.
- Secrets. A script reads them where it would anyway; PiGit's secrets stay
  in its own store.
- Windows and macOS machines. The scripts are POSIX sh on Linux, and the
  home is Linux's.
