#!/bin/sh
# Rebuild the Rex plugins that live under rex/plugins/ (ignored by git).
# Run it on a Mac with Rex installed. Versions are pinned below.
set -eu

REX_FINGERS_VERSION=v0.7.1
REX_OPEN_URL_COMMIT=db17618109181328a2f8fd252ffc808a72b6e5e4

here=$(cd "$(dirname "$0")/.." && pwd)
plugins=$here/plugins
mkdir -p "$plugins"

# rex-fingers: release program and Lua plugin. Its installer verifies the
# release checksum and edits no config. It installs into
# ~/.config/rex/plugins/rex-fingers, which is this folder through the
# ~/.config/rex symlink.
script=$(mktemp)
curl -fsSL -o "$script" https://raw.githubusercontent.com/xeind/rex-fingers/main/scripts/install.sh
REX_FINGERS_VERSION=$REX_FINGERS_VERSION sh "$script"
rm -f "$script"

# rex-open-url: clone and check out the reviewed commit.
if [ ! -d "$plugins/rex-open-url/.git" ]; then
  git clone https://github.com/tenfyzhong/rex-open-url "$plugins/rex-open-url"
fi
git -C "$plugins/rex-open-url" checkout --quiet "$REX_OPEN_URL_COMMIT"

echo "Plugins installed. Run: rex config check && rex config reload"
