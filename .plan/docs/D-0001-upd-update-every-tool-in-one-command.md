---
id: D-0001
title: 'upd: update every tool in one command'
kind: spec
status: draft
tasks:
- T-0027
created_at: '2026-12-16T00:14:17Z'
updated_at: '2026-12-16T00:15:12Z'
---

# upd: update every tool on the box in one command

## Why

The owner updates uv, uv tools, brew, npm globals, Claude Code and apt by
hand, ad hoc, several times a week. One command that does it all, safely,
on any box the dotfiles land on.

## Goals

- One command, `upd`, runs every update that applies to this box.
- A 7-day cooldown on uv tools and npm globals, where most supply-chain
  attacks land (hijacked releases pulled within hours).
- Works on Linux, macOS, WSL and containers; a missing tool is skipped.

## Non-goals

- No cooldown on brew (formulae change only through reviewed PRs and
  pinned checksums), Claude Code or Kiro (first-party self-updaters).
- No config file, profiles or per-tool flags (no abstraction before the
  second use). No macOS `softwareupdate`, no dnf/pacman until a box needs it.
- Never runs at shell startup or on a timer.

## Approaches

- **Stowed script package `upd` (picked):** `upd/.local/bin/upd`, POSIX sh,
  on PATH via `~/.local/bin`. Fits the package conventions; plain stow
  installs it.
- Repo-root script (like `theme.sh`): needs the checkout path to run, not
  on PATH; rejected.
- zsh function in a `zsh-*` package: only on fresh boxes, never on
  shell-config hosts; rejected. zsh as the script language: not on vanilla
  boxes, no shellcheck; rejected (owner agreed: POSIX sh).

## Design

`upd/.local/bin/upd`, POSIX sh, `set -eu`, about 100 lines, shellcheck and
shfmt clean, output prefixed `dotfiles: `. Each step runs only when its tool
is on PATH; missing tools are skipped silently. Order:

1. `uv self update` (owner decision: uv is always the native install; a brew-installed tool's updater fails loudly in the summary, no ownership checks).
2. `uv tool upgrade --all --exclude-newer "7 days"`.
3. `brew update`, then `brew upgrade`.
4. `npm update -g --min-release-age 7` (after brew, so it uses brew's new node).
5. `claude update`.
6. `kiro-cli update`.
7. apt, last because it may prompt: `apt-get update` then `apt-get upgrade`,
   through `sudo` unless already root, so password and Y/n prompts follow the
   system's own configuration. With no sudo and not root, it prints the
   commands instead.

A failing step doesn't stop the rest; a closing summary names what failed and
the exit code is non-zero. `upd -n` prints the commands without running them.

## Rule changes (owner decision, 2026-12-16)

CLAUDE.md's "No sudo" rule bends for `upd`: it may run the system package
manager through sudo, interactively, with the system's normal prompts.

## Docs

README packages table line; Updating section points at `upd`. The package's
first comment paragraph is its `bootstrap.sh --pick` description.

## Testing

shellcheck, shfmt, `./check.sh`; `upd -n` on this host; a real run in an
Ubuntu Docker container as root (apt path, missing tools skipped).
