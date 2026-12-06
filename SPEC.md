# PiGit dotfiles, format 1

Proposal. A dotfiles repository is what PiGit runs on a machine you add: the
Nix install, the agent installs, a setup of your own, the files and skills
your agents use. pigitdev/dotfiles is the one PiGit uses when you choose
none. You fork it, or start from nothing, and change what you want; an
organisation keeps one for its people, and a person keeps theirs on top.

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
├── skills/
│   └── review-pr/
│       └── SKILL.md         copied to each agent that reads skills
├── home/
│   └── .gitconfig           placed in the home folder, where nothing is
└── README.md
```

Every folder is optional. What a repository leaves out comes from the one it
builds on (§3), and in the end from pigitdev/dotfiles.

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
| Agent | `agents/` | You press Install beside an agent the machine lacks | the agent's package |
| Skills | `skills/` | After setup, and when the folder changed | none: copied, not run |
| Home | `home/` | After setup, and when the folder changed | none: copied, not run |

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

[agents]
install = ["codex"]         # installed by setup's end, not only on Install

[skills]
agents = ["claude-code", "codex"]

[home]
replace = false             # a file already there is left and named
```

| Key | Type | Rule |
| --- | --- | --- |
| `format` | integer | `1`. PiGit refuses a higher format: "These dotfiles were written for a newer PiGit." |
| `name`, `description` | string | Shown in Preferences. At most 80 and 400 characters |
| `extends` | string | `github:owner/repo@commit`, or a Git URL with `@commit`. A commit, never a branch. One level is followed per repository, at most four in a chain |
| `[setup] interactive` | bool | The setup script gets a terminal. Default false |
| `[nix] interactive` | bool | Default true: the Nix installer asks for sudo |
| `[agents] install` | array | Agents installed after setup, from `claude-code`, `codex`, `pi` |
| `[skills] agents` | array | Which agents get the skills. Default all that read them |
| `[home] replace` | bool | Replace a different file already there. Default false |

The file is optional. A repository with none is format 1, extends
pigitdev/dotfiles, and uses each folder's defaults.

## 4. Skills and home files

`skills/<name>/` is copied whole to each agent's own place on the machine:
`~/.claude/skills/<name>` for Claude Code, `~/.codex/skills/<name>` for Codex.
A skill of the same name already there and not written by PiGit is left, and
named on the step's line.

`home/` mirrors the home folder: `home/.gitconfig` becomes `~/.gitconfig`,
`home/.config/starship.toml` becomes `~/.config/starship.toml`. A file is
copied where none is, and left where one differs unless `replace` is set.
PiGit keeps a list of what it placed, so a later change to the repository
updates its own files and never anything else. Nothing under `home/` may be
a link, or name `.ssh/`, `.pigit/` or PiGit's own folders.

## 5. Where it comes from, and how it reaches a machine

- You choose it once, in Preferences: a repository link, which PiGit reads at
  one commit, or a folder on this computer. Neither is ever read from a
  project, so a repository you open cannot change what runs on your
  machines.
- PiGit reads the files at home, where your Git sign-in is, and sends the
  tree to the machine over the link it already has, into
  `~/.local/share/pigit/dotfiles/<commit>/`. The machine needs no Git and no
  access to a private repository.
- A newer commit is said, not taken: Preferences shows it with what changed,
  and you choose to use it.
- Each step's line names the file it runs (`acme/dotfiles · setup/index.sh`)
  and can show its text before it runs.

## 6. In PiGit

- Preferences, Devices: one row for the dotfiles, with the repository and its
  commit, or the folder, and under it the file each step resolves to, from
  this repository or the one it extends. Open shows a file in a tab; for a
  folder on this computer it is editable there.
- The moving line on a machine adds "Running your setup", "Placing your
  files" and "Copying 2 skills" as steps, each with its file's path and
  Show script.
- An organisation shares its repository's link; a person's own extends it.
- PiGit carries its own copy of pigitdev/dotfiles at the commit it was
  released with, so setting up a machine never waits on GitHub.

## 7. Not in format 1

- Running a step on a schedule, or on every connect.
- Secrets. A script reads them where it would anyway; PiGit's secrets stay
  in its own store.
- Windows and macOS machines. The scripts are POSIX sh on Linux.
