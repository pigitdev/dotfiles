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
│   └── environment/
│       └── packages.toml    what a new workspace environment starts with
├── agents/
│   ├── index.sh             installs any agent's CLI
│   ├── bot.nix              the programs of a team's bot, on its server
│   └── claude-code.sh       installs one agent, instead of index.sh
├── flake.nix                a Home Manager configuration named pigit
├── flake.lock
├── home/
│   ├── home.nix             the agents' instructions and skills
│   └── packages.toml        your own packages, on every machine
├── skills/
│   └── match-commit-style/
│       └── SKILL.md         read by home.nix for each agent
├── AGENTS.md                read by home.nix as each agent's instructions
└── README.md
```

The home's `flake.nix` is at the root, not in `home/`: the repository reaches
a machine as a plain folder, and a flake in a plain folder reads only the
files under it, so it could not read `skills/` or `AGENTS.md` from `home/`.

Every folder is optional. What a repository leaves out comes from the one it
builds on (§3), and in the end from pigitdev/dotfiles. A person who knows no
Nix changes `skills/`, `AGENTS.md`, the scripts and the two
`packages.toml`; `home.nix` is there for whoever wants more.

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
| Home | `flake.nix`, `home/` | After setup, and when the repository's commit changed | none: Home Manager, not a script |
| Agent | `agents/` | You press Install beside an agent the machine lacks, where no workspace environment provides it (§5) | the agent's package |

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
```

| Key | Type | Rule |
| --- | --- | --- |
| `format` | integer | `1`. PiGit refuses a higher format: "These dotfiles were written for a newer PiGit." |
| `name`, `description` | string | Shown in Preferences. At most 80 and 400 characters |
| `extends` | string | `github:owner/repo@commit`, or a Git URL with `@commit`. A commit, never a branch. At most four repositories in a chain |
| `[setup] interactive` | bool | The setup script gets a terminal. Default false |
| `[nix] interactive` | bool | Default true: the Nix installer asks for sudo |

The file is optional. A repository with none is format 1, extends
pigitdev/dotfiles, and uses each folder's defaults. pigitdev/dotfiles
itself extends nothing.

## 4. The home

The root `flake.nix` is a standalone Home Manager flake with one
configuration, `homeConfigurations.pigit`, whose module is `home/home.nix`.
PiGit applies it as you, with no root:

```sh
nix run home-manager/<pinned commit> -- switch -b pigit-backup --impure \
  --flake "$PIGIT_DOTFILES#pigit"
```

- `--impure` lets one configuration serve every account and system:
  `home.nix` reads `USER` and `HOME` from the environment rather than naming
  a person, and `flake.nix` builds for `builtins.currentSystem`.
- Home Manager links what it manages into the home from the Nix store. A file
  already there that it did not write stops it with "Existing file … would be
  clobbered", unless `-b` is given; PiGit passes `-b pigit-backup`, so such a
  file is moved aside to `<file>.pigit-backup` and the step's line names it.
- Each apply is a generation. Undo on the step's line goes back to the one
  before.
- `flake.lock` pins nixpkgs and Home Manager, so every machine gets the same
  home from the same commit.

The home configures the agents and never installs them (§5). pigitdev's
`home.nix` points both at the repository's own files:

```nix
programs.claude-code = {
  enable = true;
  package = null;          # never the home's: §5
  context = ../AGENTS.md;  # ~/.claude/CLAUDE.md
  skills = ../skills;      # ~/.claude/skills/<name>/
};
programs.codex = {
  enable = true;
  package = null;
  context = ../AGENTS.md;  # ~/.codex/AGENTS.md
  skills = ../skills;      # ~/.codex/skills/<name>/
};
```

`package` stays `null` in a fork too. An agent's CLI in the home would be a
second copy beside the one `agents/` or an environment installs, and Nix
refuses two packages that put the same command in one profile.

A fork that declares an agent's `settings` should also set
`mutableSettings = true`, which merges them into a writable file. Without
it the settings file is a read-only link, and a choice made inside the agent
cannot be saved.

## 5. Packages and agents' CLIs

A session gets packages from two places, and a dotfiles repository feeds
both.

| | The workspace's | Yours |
| --- | --- | --- |
| File | `env/packages.toml` in the workspace | `home/packages.toml` in your dotfiles |
| Who gets them | Everyone whose sessions use the workspace | You, on every machine you add |
| Installed by | The workspace's environment, a dev shell | Your home, by Home Manager |
| Changed | On the Machines page, or in the workspace by hand | In your dotfiles |
| On `PATH` in a session | First | After the workspace's |

**The workspace's.** A workspace's `env/` holds `flake.nix`, `flake.lock` and
`packages.toml`. `flake.nix` is always PiGit's own, which reads
`packages.toml`; dotfiles never supply it, so PiGit can keep changing its
channel and updating its packages. When PiGit gives a workspace an
environment, `packages.toml` starts from the dotfiles'
`nix/environment/packages.toml`, from the person who gives it one. That file
has the keys `packages`, `agents`, `unfree` and `[vars]`, and PiGit adds
`format` and its package `index`. It is copied once: afterwards the
workspace's file is its own, and changing the dotfiles changes no workspace
that has an environment. Along `extends`, the nearest
`nix/environment/packages.toml` is used whole, never joined, because what it
lists reaches everyone in the workspace. An organisation's dotfiles so give
its workspaces their baseline.

**Yours.** `home/packages.toml` has `packages` and `unfree`, both lists of
nixpkgs attribute names (`fd`, `python313Packages.black`). The home installs
them, so they change no file of a workspace and no one else gets them. They
are on `PATH` in every session, inside a workspace's dev shell and outside
any; where the workspace has the same command, the workspace's runs. Along
`extends` the lists are joined: the organisation's first, then yours, in the
one resolved file PiGit sends. A name nixpkgs lacks stops the home with
"home/packages.toml names fd2, which nixpkgs does not have." An agent's CLI
is never listed here; `agents/` installs it.

An example. Acme's workspace environment lists `nodejs_22` and
`postgresql_16`. Kofi's `home/packages.toml`, which extends Acme's dotfiles,
adds `httpie` and `fd`. Kofi's sessions in that workspace have all four. Ama,
in the same workspace, has Acme's two and whatever her own home lists.

**An agent's CLI** comes from exactly one place for a session:

| The session runs | Its agent's CLI comes from | Installed by |
| --- | --- | --- |
| In a workspace whose environment lists the agent | The environment's `agents` | Building the workspace's dev shell |
| On a machine with no such environment, as quick add sets up | Your Nix profile | `agents/`, when you press Install |
| On a team's server, as the team's bot | `agents/bot.nix`, pinned by `flake.lock` | `sudo pigit-accounts bot setup` |
| Anywhere | Never your home | |

A machine that got an agent from `agents/` and later a workspace
environment with the same agent has two copies; the environment's is first
on `PATH`, so it runs, and the profile's stays for sessions outside that
workspace. `home/packages.toml` names no agent's CLI: the home stops with
"home/packages.toml names codex, an agent's CLI, which agents/ or a
workspace's environment installs."

## 6. Where it comes from, and how it reaches a machine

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

## 7. In PiGit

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

## 8. Open

- PiGit writes its own files for a session on a machine, such as the tools a
  thread gives its agent. Before format 1 is fixed, check that none of them
  is a file `programs.claude-code` or `programs.codex` keeps read-only.
- A first apply downloads nixpkgs and builds the home; how long that takes
  on a small server is to be measured.
- The machine daemon reads the login environment once, when it starts. A
  home that changes `PATH`, or the first package a machine's profile gets
  before `PATH` names it, reaches sessions only after the daemon restarts;
  PiGit should restart it after a first apply, once no session runs.
- `extends` for the home: Home Manager composes modules, so a person's
  `home.nix` could import the organisation's instead of replacing it. Format
  1 replaces `flake.nix` and `home/` whole; importing is for later.

## 9. Not in format 1

- Running a step on a schedule, or on every connect.
- Taking a package of the organisation's out of your own list, or out of a
  workspace's: yours only adds.
- Secrets. A script reads them where it would anyway; PiGit's secrets stay
  in its own store.
- Windows and macOS machines. The scripts are POSIX sh on Linux, and the
  home is Linux's.
