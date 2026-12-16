#!/bin/sh
# check.sh: validate the repo. Parses every tmux, zsh, git and Ghostty config,
# lints the shell scripts and dry-runs stow for every package. Read-only:
# nothing is installed or linked. Exits non-zero if anything fails.
set -eu
cd "$(dirname "$0")"

failed=0
# Colour on a tty unless NO_COLOR; plain Unicode: fresh boxes lack Nerd Fonts
c() { if [ -t "$1" ] && [ -z "${NO_COLOR:-}" ]; then printf '\033[%sm%s\033[0m %s\n' "$2" "$3" "$4"; else printf '%s %s\n' "$3" "$4"; fi; }
ok() { c 1 32 'dotfiles: ✔ ok  ' "$1"; }
fail() {
  c 2 '1;31' 'dotfiles: ✖ FAIL' "$1" >&2
  failed=1
}
warn() { c 2 33 'dotfiles: ⚠ warn' "$1" >&2; }
have() { command -v "$1" >/dev/null 2>&1; }

# Packages are the top-level directories, except the test image and docs.
# No case in $( ): macOS sh, bash 3.2, ends it at a pattern's ), and shfmt
# strips the ( that would guard it
packages=$(for d in */; do [ "$d" = test/ ] || [ "$d" = docs/ ] || printf '%s ' "${d%/}"; done)

# tmux: parse on a throwaway server that loads no config. These must be
# separate tmux calls: chained with \; the exit status comes from the last
# command, so a parse error would still exit 0
if have tmux; then
  sock=check-$$
  tmux -L "$sock" -f /dev/null new -d
  for f in */.config/tmux/tmux.conf; do
    if tmux -L "$sock" source-file -n "$f"; then ok "$f"; else fail "$f"; fi
  done
  tmux -L "$sock" kill-server
else
  warn "tmux not installed; tmux configs not checked"
fi

# zsh: syntax only, so it's safe on a host whose shell is shell-config's
if have zsh; then
  for f in zsh-*/.zshrc; do
    if zsh -n "$f"; then ok "$f"; else fail "$f"; fi
  done
else
  warn "zsh not installed; zsh configs not checked"
fi

# git: parse the file alone, so this machine's own config isn't involved
if have git; then
  for f in */.config/git/config; do
    if git config -f "$f" --list >/dev/null; then ok "$f"; else fail "$f"; fi
  done
else
  warn "git not installed; git config not checked"
fi

# Ghostty: it reports config errors only in its logs, so catch them here
if have ghostty; then
  for f in */.config/ghostty/config.ghostty; do
    if ghostty +validate-config --config-file="$f" >/dev/null; then ok "$f"; else fail "$f"; fi
  done
else
  warn "ghostty not installed; Ghostty config not checked"
fi

# Scripts: shellcheck picks sh or bash from each shebang. upd is a command
# on PATH, so it has no .sh to find it by
scripts="$(find . -name '*.sh' -not -path './.git/*' | sort) ./upd/.local/bin/upd"
if have shellcheck; then
  for f in $scripts; do
    if shellcheck "$f"; then ok "$f"; else fail "$f"; fi
  done
else
  warn "shellcheck not installed; scripts not linted"
fi

# Stow: dry-run each package on its own (variants conflict by design) into
# an empty directory, so the result depends on the repo, not this machine.
# Each root script carries its own copy of the colour helper (install.sh
# runs before the repo exists, so they can't share one): keep them identical
if [ "$(grep -h '^c() {' ./*.sh | sort -u | wc -l)" -eq 1 ]; then ok "colour helper, same in every script"; else fail "colour helper differs between: $(grep -l '^c() {' ./*.sh | tr '\n' ' ')"; fi

# stow -n always prints a "simulation mode" warning, so show output only on
# failure
target=$(mktemp -d)
trap 'rm -rf "$target"' EXIT
for p in $packages; do
  if out=$(stow -n -t "$target" "$p" 2>&1); then
    ok "stow $p"
  else
    fail "stow $p"
    printf '%s\n' "$out" >&2
  fi
done

# Packages hardcode ~/.config (CLAUDE.md, convention 4)
if [ -n "${XDG_CONFIG_HOME:-}" ] && [ "$XDG_CONFIG_HOME" != "$HOME/.config" ]; then
  warn "XDG_CONFIG_HOME is $XDG_CONFIG_HOME; packages assume ~/.config"
fi

if [ "$failed" -ne 0 ]; then
  c 2 '1;31' 'dotfiles: ✖' "checks failed" >&2
  exit 1
fi
c 1 '1;32' 'dotfiles: ✔' "all checks passed"
