#!/bin/sh
# claude: Claude Code's status line: where the session is and its git
# state, as `projects/private ⎇ main ↑1↓2 !+*?≡`: commits ahead of and
# behind upstream (as of the last fetch), then conflicts, staged changes,
# unstaged changes, untracked files and stashes. The path is relative to
# $TBOSS_SHARES when it's set and the session is under it, else to ~. Only
# this script is stowed: Claude Code rewrites ~/.claude/settings.json
# itself, so its statusLine entry is added by hand once per host (README)
set -eu

# Claude Code passes the session as JSON on stdin. No jq on a vanilla box,
# so sed takes the one field needed; a path with a quote or backslash in it
# falls back to the directory Claude Code runs this in
dir=$(sed -n 's/.*"current_dir": *"\([^"\\]*\)".*/\1/p' | head -n 1)
[ -n "$dir" ] || dir=$PWD

# shellcheck disable=SC2088 # a literal ~, for display
if [ -n "${TBOSS_SHARES:-}" ] && [ "${dir#"${TBOSS_SHARES%/}"/}" != "$dir" ]; then
  show=${dir#"${TBOSS_SHARES%/}"/}
elif [ "$dir" = "$HOME" ]; then
  show="~"
elif [ "${dir#"$HOME"/}" != "$dir" ]; then
  show="~/${dir#"$HOME"/}"
else
  show=$dir
fi

# Outside a repo, or with no git, the path alone. One git status gives
# every marker. --show-stash needs git 2.35, so an older one (22.04's 2.34)
# is asked again without it and shows no stash marker. --no-optional-locks:
# this runs on every refresh, and must never take index.lock from under a
# commit in another terminal
st() { git --no-optional-locks -C "$dir" status --porcelain=v2 --branch "$@" 2>/dev/null; }
if out=$(st --show-stash) || out=$(st); then
  printf '%s' "$show"
  printf '%s\n' "$out" | awk '
    /^# branch\.oid /  { oid = substr($3, 1, 7) }
    /^# branch\.head / { head = $3 }
    /^# branch\.ab /   { ahead = substr($3, 2) + 0; behind = substr($4, 2) + 0 }
    /^# stash /        { stash = 1 }
    /^[12] / {
      if (substr($2, 1, 1) != ".") staged = 1
      if (substr($2, 2, 1) != ".") unstaged = 1
    }
    /^u /  { conflict = 1 }
    /^\? / { untracked = 1 }
    END {
      # A detached HEAD shows its short commit
      if (head == "(detached)") head = oid
      ab = (ahead ? "↑" ahead : "") (behind ? "↓" behind : "")
      flags = (conflict ? "!" : "") (staged ? "+" : "") (unstaged ? "*" : "") \
        (untracked ? "?" : "") (stash ? "≡" : "")
      printf " \033[36m⎇ %s\033[0m", head
      if (ab != "") printf " %s", ab
      if (flags != "") printf " \033[33m%s\033[0m", flags
    }'
else
  printf '%s' "$show"
fi
