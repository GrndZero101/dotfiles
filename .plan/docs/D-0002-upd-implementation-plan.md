---
id: D-0002
title: upd implementation plan
kind: plan
status: draft
tasks:
- T-0027
created_at: '2026-12-16T00:15:08Z'
updated_at: '2026-12-16T00:15:12Z'
---

# upd Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** One command, `upd`, that runs every tool update that applies to this box.

**Architecture:** A stowed package `upd/.local/bin/upd` (POSIX sh). Each step is guarded by `command -v`; a `run` helper executes or, with `-n`, prints; failures are collected and summarised. A stub-based test (`test/upd.sh`) runs it with a PATH holding only fake tools, so nothing real is ever executed.

**Tech Stack:** POSIX sh, GNU Stow, shellcheck, shfmt, Docker (manual run).

**Spec:** D-0001 (`.plan/docs/D-0001-upd-update-every-tool-in-one-command.md`)

## Global Constraints

- POSIX `sh`, `set -eu`, about 100 lines, shellcheck clean, `shfmt --indent=2 --case-indent`.
- Output prefixed `dotfiles: `; progress to stdout, errors to stderr.
- Cooldown exactly: `uv tool upgrade --all --exclude-newer "7 days"` and `npm update -g --min-release-age 7`. None on brew, claude, kiro-cli.
- Step order: uv self update, uv tool upgrade, brew update, brew upgrade, npm, claude update, kiro-cli update, apt-get update, apt-get upgrade.
- apt goes through `sudo` unless `id -u` is 0; no sudo and not root: print the commands, don't fail.
- Comment the why, never the what. First comment paragraph starts `# upd: ` (bootstrap.sh --pick shows it).

## Review Focus

1. A tool installed by brew instead of natively (owner: never expected): its own updater runs, fails, and shows in the summary; no ownership check.
2. Not root and no `sudo` on PATH: apt commands printed as a hint, exit 0.
3. One step fails mid-run: later steps still run, summary names it on stderr, exit 1.
4. No tool installed at all: prints `dotfiles: nothing to update`, exit 0.
5. `-n` executes nothing; an unknown argument prints usage to stderr and exits 2.

---

### Task 1: the `upd` package

**Files:**
- Create: `upd/.local/bin/upd` (executable)
- Create: `test/upd.sh` (executable)
- Modify: `check.sh` (lint `upd` too: its name has no `.sh`)
- Modify: `.pre-commit-config.yaml` (shellcheck and shfmt `files:` also match `^upd/\.local/bin/upd$`)
- Modify: `README.md` (packages table row, "Everything each package sets up" bullet, Updating row)
- Modify: `CLAUDE.md` (shell-config boundary: "No `sudo`" bends for `upd`'s interactive system package manager run)

**Interfaces:**
- Produces: `upd [-n]`. Exit 0 all done or nothing to do; 1 a step failed; 2 usage.

- [ ] **Step 1: Write the failing test `test/upd.sh`**

Builds a temp dir of stubs; each stub is `#!/bin/sh` that appends `"<name> $*"` to `$log` and exits with a per-stub code (default 0). `id` stub prints `$FAKE_UID`. Runs `/bin/sh upd/.local/bin/upd` with `PATH=$stubs` only (no real tool reachable). Scenarios, each asserting the log and exit code:

- `all_tools`: uv, brew, npm, claude, kiro-cli, sudo, apt-get, FAKE_UID=1000 → log equals, in order:
  `uv self update`, `uv tool upgrade --all --exclude-newer 7 days`, `brew update`, `brew upgrade`, `npm update -g --min-release-age 7`, `claude update`, `kiro-cli update`, `sudo apt-get update`, `sudo apt-get upgrade`; exit 0.
- `root`: apt-get only, FAKE_UID=0 → `apt-get update`, `apt-get upgrade` with no sudo line.
- `no_sudo`: apt-get only, FAKE_UID=1000, no sudo stub → apt-get never called, stdout contains `sudo apt-get update`, exit 0.
- `failure`: npm stub exits 1 → claude and kiro-cli still logged, stderr contains `npm`, exit 1.
- `empty`: no stubs except id → stdout `dotfiles: nothing to update`, exit 0.
- `dry_run`: all tools with `-n` → log empty, stdout lists every command.
- `usage`: `-x` → exit 2, stderr contains `usage`.

The `sudo` stub logs `sudo <args>` and exits 0 without running its arguments, so each apt call appears once.

- [ ] **Step 2: Run it to see it fail**

Run: `sh test/upd.sh`
Expected: FAIL (upd does not exist).

- [ ] **Step 3: Implement `upd/.local/bin/upd`**

`run()` executes `"$@"` (or prints `dotfiles: would run: …` under `-n`) and appends the step name to `failed` on non-zero, using `if "$@"; then` so `set -e` doesn't stop the run. Track whether any step ran for the "nothing to update" message. apt: `sudo` prefix unless `[ "$(id -u)" -eq 0 ]`; without sudo, print the hint. Use only builtins plus the tools themselves (the test PATH has nothing else).

- [ ] **Step 4: Run the test to see it pass**

Run: `sh test/upd.sh`
Expected: every scenario `ok`, exit 0.

- [ ] **Step 5: Lint coverage, docs, gate**

Add `upd/.local/bin/upd` to check.sh's script list and the pre-commit shellcheck/shfmt `files:`. Write the README and CLAUDE.md lines. Run: `./check.sh && prek run --all-files`
Expected: all checks pass, `stow upd` ok.

- [ ] **Step 6: Real runs**

`upd -n` on this host: lists uv, brew, npm, claude, apt commands, no kiro-cli.
`docker run --rm -it -v "$PWD:/repo:ro" -u root ubuntu:24.04 sh /repo/upd/.local/bin/upd`: runs apt-get update and upgrade without sudo, skips the rest, exit 0.

- [ ] **Step 7: Commit**

`git commit -m "feat(upd): update every tool on the box in one command" -m "$(tp --no-json task trailer ID)"`, then `tp task done ID --fold-plan`.
