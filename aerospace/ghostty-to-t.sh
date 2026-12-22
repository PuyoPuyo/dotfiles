#!/bin/bash
# Bring Ghostty to workspace T, launching it first if it isn't running.
A=/opt/homebrew/bin/aerospace
GHOSTTY=com.mitchellh.ghostty
find_win() { "$A" list-windows --monitor all --app-bundle-id "$GHOSTTY" --format '%{window-id}' | head -1; }

win=$(find_win)
if [ -z "$win" ]; then
  open -a Ghostty
  for _ in $(seq 50); do  # wait up to ~5s for the window to appear
    win=$(find_win)
    [ -n "$win" ] && break
    sleep 0.1
  done
fi
[ -z "$win" ] && exit 1

"$A" move-node-to-workspace --window-id "$win" T
"$A" workspace T
