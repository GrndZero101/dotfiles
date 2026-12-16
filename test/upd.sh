#!/bin/sh
# test/upd.sh: runs upd against fake tools. PATH holds only the fakes, so no
# real updater, sudo or apt-get can ever run, whatever this machine has
# installed. Each fake records its arguments in a log that the checks read
set -eu
cd "$(dirname "$0")/.."
upd=$PWD/upd/.local/bin/upd
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
failed=0

ok() { printf 'dotfiles: ok   %s\n' "$1"; }
bad() {
  printf 'dotfiles: FAIL %s\n' "$1" >&2
  failed=1
}
check() {
  label=$1
  shift
  if "$@"; then ok "$label"; else bad "$label"; fi
}

# scenario UID: a fresh, empty set of fakes; upd asks `id -u` whether to sudo
scenario() {
  bin=$tmp/$1
  log=$bin.log
  mkdir "$bin"
  : >"$log"
  printf '#!/bin/sh\necho %s\n' "$2" >"$bin/id"
  chmod +x "$bin/id"
}

# fake NAME [EXIT]: a tool that logs "NAME [arg] [arg]..." and exits with
# EXIT. One bracket pair per argument, so '7 days' and 7 days differ
fake() {
  printf '#!/bin/sh\n{ printf %%s %s; printf " [%%s]" "$@"; echo; } >>"%s"\nexit %s\n' "$1" "$log" "${2:-0}" >"$bin/$1"
  chmod +x "$bin/$1"
}
all_fakes() { for t in uv brew npm claude kiro-cli sudo apt-get; do fake "$t"; done; }

# Runs upd with only the fakes on PATH; sets status, out and err
run() {
  out=$bin.out err=$bin.err
  if PATH=$bin /bin/sh "$upd" "$@" >"$out" 2>"$err"; then status=0; else status=$?; fi
}
log_is() { printf '%s\n' "$@" | cmp -s - "$log"; }
says() { grep -q -- "$2" "$1"; }

scenario all 1000
all_fakes
run
check "every tool, in order, with the cooldowns" log_is \
  'uv [self] [update]' 'uv [tool] [upgrade] [--all] [--exclude-newer] [7 days]' \
  'brew [update]' 'brew [upgrade]' 'npm [update] [-g] [--min-release-age] [7]' \
  'claude [update]' 'kiro-cli [update]' 'sudo [apt-get] [update]' 'sudo [apt-get] [upgrade]'
check "every tool: exit 0" [ "$status" -eq 0 ]
check "every tool: says done" says "$out" 'dotfiles: done'

scenario root 0
fake sudo
fake apt-get
run
check "root: apt-get without sudo" log_is 'apt-get [update]' 'apt-get [upgrade]'

scenario nosudo 1000
fake apt-get
run
check "no sudo: apt-get not run" [ ! -s "$log" ]
check "no sudo: prints the commands" says "$out" 'apt-get update'
check "no sudo: exit 0" [ "$status" -eq 0 ]

scenario failure 1000
all_fakes
fake npm 1
run
check "failure: later steps still run" says "$log" 'kiro-cli \[update\]'
check "failure: names the failed step" says "$err" 'npm'
check "failure: exit 1" [ "$status" -eq 1 ]

scenario empty 1000
run
check "nothing installed: says so" says "$out" 'dotfiles: nothing to update'
check "nothing installed: exit 0" [ "$status" -eq 0 ]

scenario dryrun 1000
all_fakes
run -n
check "-n: runs nothing" [ ! -s "$log" ]
check "-n: lists the commands" says "$out" 'sudo apt-get upgrade'
check "-n: exit 0" [ "$status" -eq 0 ]

scenario usage 1000
run -x
check "unknown option: exit 2" [ "$status" -eq 2 ]
check "unknown option: usage on stderr" says "$err" 'usage'

if [ "$failed" -ne 0 ]; then
  printf 'dotfiles: upd tests failed\n' >&2
  exit 1
fi
printf 'dotfiles: upd tests passed\n'
