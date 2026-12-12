#!/bin/sh
# theme.sh [name]: pick this machine's tmux theme. With no name it opens fzf
# over the themes with each palette as swatches, or lists them without fzf.
# It writes ~/.config/tmux/theme.conf, outside the repo, so machines can
# differ and the repo stays clean; the tpm tmux variants read it before
# their default, dark2026. tmux reads it only when it starts, so this
# refuses inside tmux and while a tmux server is running.
set -eu
cd "$(dirname "$0")"

# Colour on a tty unless NO_COLOR; plain Unicode: fresh boxes lack Nerd Fonts
c() { if [ -t "$1" ] && [ -z "${NO_COLOR:-}" ]; then printf '\033[%sm%s\033[0m %s\n' "$2" "$3" "$4"; else printf '%s %s\n' "$3" "$4"; fi; }
say() { c 1 36 dotfiles: "$*"; }
note() { c 1 33 'dotfiles: ⚠' "$*"; }
die() {
  c 2 '1;31' 'dotfiles: ✖' "$*" >&2
  exit 1
}
have() { command -v "$1" >/dev/null 2>&1; }

# Catppuccin's own flavours come from its plugin, the rest from themes/
themefile() {
  case $1 in
    catppuccin-*) echo "$HOME/.config/tmux/plugins/tmux/themes/catppuccin_${1#catppuccin-}_tmux.conf" ;;
    *) echo "$HOME/.config/tmux/themes/$1.conf" ;;
  esac
}

[ $# -le 1 ] || die "give one theme name, or none to choose"
conf="$HOME/.config/tmux/theme.conf"
themes=$(for f in tmux-full/.config/tmux/themes/*.conf; do f=${f##*/} && printf '%s ' "${f%.conf}"; done)
themes="${themes}catppuccin-mocha catppuccin-macchiato catppuccin-frappe catppuccin-latte"
now=$(sed -n 's/^# theme: //p' "$conf" 2>/dev/null || :)

# Settled before the picker opens, so nothing is picked in vain
busy=""
[ -z "${TMUX:-}" ] || busy="you're inside tmux, which keeps its colours until it restarts. Quit it (tmux kill-server), then rerun this from a plain terminal"
[ -n "$busy" ] || ! tmux has-session 2>/dev/null ||
  busy="tmux is running and would keep its colours. Quit it (tmux kill-server), then rerun this"
if [ $# -eq 0 ] && { [ -n "$busy" ] || ! have fzf || [ ! -t 1 ]; }; then
  say "themes: $themes"
  say "this machine: ${now:-dark2026 (the default)}. Pick one: ./theme.sh [name]"
  [ -z "$busy" ] || note "to switch: $busy"
  exit 0
fi

if [ $# -eq 1 ]; then
  case " $themes " in *" $1 "*) ;; *) die "unknown theme: $1. Choose from: $themes" ;; esac
  [ -z "$busy" ] || die "$busy"
  pick=$1
else
  # Swatches from the file's @thm_* lines; fzf's sh expands this later
  # shellcheck disable=SC2016
  preview='[ -f {2} ] || { echo "not installed: {2}"; exit; }
    sed -n "s/^set -o*gq* @thm_\([a-z_0-9]*\) \"#\(..\)\(..\)\(..\)\"/\1 \2 \3 \4/p" {2} |
      while read -r n r g b; do printf "\033[48;2;%d;%d;%dm      \033[0m %s\n" 0x$r 0x$g 0x$b "$n"; done'
  pick=$(for t in $themes; do
    if [ "$t" = "${now:-dark2026}" ]; then m=" ● this machine"; else m=""; fi
    printf '%s%s\t%s\n' "$t" "$m" "$(themefile "$t")"
  done | SHELL=/bin/sh fzf --reverse --prompt 'theme> ' --delimiter '\t' --with-nth 1 \
    --header 'Enter: pick   Esc: cancel' --preview "$preview" | cut -d' ' -f1 | cut -f1)
  [ -n "$pick" ] || { say "nothing picked; nothing changed" && exit 0; }
fi

file=$(themefile "$pick")
[ -f "$file" ] || die "$file is missing: install a tpm tmux variant first (./bootstrap.sh tmux-full)"
say "writing $conf: $pick"
mkdir -p "${conf%/*}"
printf '# theme: %s\n# Written by theme.sh, for this machine only.\nsource %s\n' "$pick" "$file" >"$conf"

# Ghostty's name for the same theme. Its config is shared through the repo,
# so this only says what to set there
case $pick in
  dark2026) g="Dark 2026" ;;
  tokyonight-night) g="TokyoNight Night" ;;
  tokyonight-storm) g="TokyoNight Storm" ;;
  tokyonight-moon) g="TokyoNight Moon" ;;
  tokyonight-day) g="TokyoNight Day" ;;
  catppuccin-mocha) g="Catppuccin Mocha" ;;
  catppuccin-macchiato) g="Catppuccin Macchiato" ;;
  catppuccin-frappe) g="Catppuccin Frappe" ;;
  catppuccin-latte) g="Catppuccin Latte" ;;
esac
say "done. Start tmux to see it. To match Ghostty: theme = $g"
