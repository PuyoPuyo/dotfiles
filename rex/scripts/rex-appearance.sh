#!/bin/bash
# Copy Rex.app appearance settings (Workspace.* prefs) between Macs.
#   rex-appearance.sh export [file]   # this Mac -> file
#   rex-appearance.sh import [file]   # file -> this Mac (quit Rex first)
set -euo pipefail
DOMAIN=com.superlogical.rex
FILE=${2:-"$(cd "$(dirname "$0")/.." && pwd)/appearance.plist"}

# Merge through `defaults` so cfprefsd sees the change; copying the .plist directly gets overwritten.
case ${1:-} in
export)
  defaults export "$DOMAIN" - | /usr/bin/python3 -c '
import plistlib, sys
skip = {"Workspace.programActivitySeen", "Workspace.lastFocusedSession", "Workspace.launchKeyboardLayoutID"}
p = plistlib.loads(sys.stdin.buffer.read())
out = {k: v for k, v in p.items() if k.startswith("Workspace.") and k not in skip}
plistlib.dump(out, open(sys.argv[1], "wb"))
print(f"exported {len(out)} keys to {sys.argv[1]}")' "$FILE"
  ;;
import)
  [ -f "$FILE" ] || { echo "no file: $FILE" >&2; exit 1; }
  if pgrep -xq Rex; then echo "quit Rex first, it overwrites prefs on exit" >&2; exit 1; fi
  defaults export "$DOMAIN" - | /usr/bin/python3 -c '
import plistlib, sys
p = plistlib.loads(sys.stdin.buffer.read())
new = plistlib.load(open(sys.argv[1], "rb"))
p.update(new)
plistlib.dump(p, sys.stdout.buffer)
print(f"imported {len(new)} keys", file=sys.stderr)' "$FILE" | defaults import "$DOMAIN" -
  ;;
*) echo "usage: $0 export|import [file]" >&2; exit 2 ;;
esac
