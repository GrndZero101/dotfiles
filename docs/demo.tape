# The README's demo GIF and theme screenshots, as code. From the repo root,
# with tmux-full's plugins installed (~/.config/tmux/plugins), gitmux, fzf
# and IosevkaTerm Nerd Font: vhs docs/demo.tape
#
# The hidden setup builds a throwaway $HOME from this repo's tmux-full and
# the installed plugins, a demo git repo, and its own tmux server, so no
# real session, path, prompt, host name or time zone is recorded. tmux
# starts bash as a login shell, so ~/.bash_profile loads the demo prompt
# over the system's user@host one.

Output docs/demo.gif
Require tmux
Require git
Require fzf
Require gitmux

Set Shell "bash"
Set FontFamily "IosevkaTerm Nerd Font Mono"
Set FontSize 16
Set Width 1280
Set Height 720
Set Padding 12
Set Framerate 24
Set TypingSpeed 55ms
# Ghostty's Dark 2026, which the default tmux theme matches
Set Theme { "name": "Dark 2026", "black": "#000000", "red": "#cd3131", "green": "#0dbc79", "yellow": "#e5e510", "blue": "#2472c8", "purple": "#bc3fbc", "cyan": "#11a8cd", "white": "#e5e5e5", "brightBlack": "#666666", "brightRed": "#f14c4c", "brightGreen": "#23d18b", "brightYellow": "#f5f543", "brightBlue": "#3b8eea", "brightPurple": "#d670d6", "brightCyan": "#29b8db", "brightWhite": "#e5e5e5", "background": "#191a1b", "foreground": "#cccccc", "selectionBackground": "#1f323b", "cursorAccent": "#191a1b", "cursor": "#bfbfbf" }

Hide
Type `export D=$PWD P=$HOME/.config/tmux/plugins H=$(mktemp -d) TZ=UTC SHELL=/bin/bash && unset TMUX TMUX_PANE TMUX_PLUGIN_MANAGER_PATH && export TMUX_TMPDIR=$H/t && export HOME=$H` Enter
Type `mkdir -p ~/t ~/.config/tmux ~/demo && ln -s "$P" ~/.config/tmux/plugins && ln -s "$D" ~/dotfiles && for f in tmux.conf scripts themes; do ln -s "$D/tmux-full/.config/tmux/$f" ~/.config/tmux/$f; done && ln -s "$D/tmux-full/.gitmux.conf" ~/.gitmux.conf` Enter
Type `printf '%s\n' 'PS1="\[\e[1;34m\]demo\[\e[0m\] \$ "' > ~/.bashrc && echo '. ~/.bashrc' > ~/.bash_profile && cd ~/demo && git init -q -b main && printf '# demo\n' > README.md && git add . && git -c user.name=demo -c user.email=demo@example.com commit -qm init && . ~/.bashrc && clear` Enter
Sleep 1s
Show

# The default theme, Dark 2026, and the git pill following the repo
Type "tmux new -s demo" Sleep 300ms Enter
Sleep 5s
Type "echo 'a change' >> README.md && touch notes.txt" Sleep 300ms Enter
Sleep 7s
Type "git status --short" Sleep 300ms Enter
Sleep 2s
Screenshot docs/theme-dark2026.png
Sleep 1s

# Another theme: theme.sh needs tmux stopped, then picks in fzf
Type "tmux kill-server" Sleep 300ms Enter
Sleep 1s
Type "~/dotfiles/theme.sh" Sleep 300ms Enter
Sleep 2s
Type@180ms "storm"
Sleep 3s
Enter
Sleep 3s
Type "tmux new -s demo" Sleep 300ms Enter
Sleep 6s
Type "git status --short" Sleep 300ms Enter
Sleep 2s
Screenshot docs/theme-tokyonight-storm.png
Sleep 2s

Hide
Type "tmux kill-server" Enter
Sleep 500ms
