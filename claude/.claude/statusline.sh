#!/bin/sh
# claude: Claude Code's status line: where the session is and its git
# branch, as `projects/private ⎇ main*` (* for uncommitted changes to
# tracked files). The path is relative to $TBOSS_SHARES when it's set and
# the session is under it, else to ~. Only this script is stowed: Claude
# Code rewrites ~/.claude/settings.json itself, so its statusLine entry is
# added by hand once per host (README)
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

# Outside a repo, or with no git, the path alone. A detached HEAD shows its
# short commit. --no-optional-locks: this runs on every refresh, and must
# never take index.lock from under a commit in another terminal
if branch=$(git -C "$dir" branch --show-current 2>/dev/null); then
  [ -n "$branch" ] || branch=$(git -C "$dir" rev-parse --short HEAD 2>/dev/null || true)
  if [ -n "$(git --no-optional-locks -C "$dir" status --porcelain --untracked-files=no 2>/dev/null)" ]; then
    branch="$branch*"
  fi
  printf '%s \033[36m⎇ %s\033[0m' "$show" "$branch"
else
  printf '%s' "$show"
fi
