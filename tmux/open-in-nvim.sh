#!/usr/bin/env bash
# Open a tmux-thumbs pick (path, path:line or path:line:col) in nvim in a new tmux pane to the right.
set -u
pick=${1:-}
pick=${pick//\`/}   # regexp-3 picks come wrapped in backticks
[ -n "$pick" ] || exit 1
line=
if [[ $pick =~ ^(.+):([0-9]+)(:[0-9]+)?$ ]]; then pick=${BASH_REMATCH[1]}; line=${BASH_REMATCH[2]}; fi
pick=${pick/#\~/$HOME}
dir=$(tmux display -p '#{pane_current_path}')
[[ $pick = /* ]] || pick=$dir/$pick
[ -e "$pick" ] || { tmux display-message "Not found: $pick"; exit 1; }
args=("$pick"); [ -n "$line" ] && args=("+$line" "$pick")
tmux split-window -h -c "$dir" nvim "${args[@]}"
