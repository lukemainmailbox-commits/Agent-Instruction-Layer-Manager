#!/bin/sh
set -eu

SRC="$(cd "$(dirname "$0")" && pwd)"
USAGE="usage: ./install.sh workspace /path/to/project | ./install.sh global"

copy_entry() {
  if [ -f "$2" ] && ! cmp -s "$1" "$2"; then
    backup="$2.bak.$(date +%Y%m%d%H%M%S)"
    cp "$2" "$backup"
    echo "Backed up existing $2 to $backup"
  fi
  cp "$1" "$2"
}

case "${1:-}" in
  workspace)
    DEST="${2:?$USAGE}"
    [ -d "$DEST" ] || { echo "not a directory: $DEST" >&2; exit 1; }
    copy_entry "$SRC/AGENTS.md" "$DEST/AGENTS.md"
    echo "Installed workspace rules into: $DEST/AGENTS.md"
    ;;
  global)
    mkdir -p "$HOME/.gemini"
    copy_entry "$SRC/AGENTS.md" "$HOME/.gemini/AGENTS.md"
    echo "Installed global rules into: $HOME/.gemini/AGENTS.md"
    ;;
  *)
    echo "$USAGE" >&2
    exit 1
    ;;
esac

echo "Verify in Antigravity: Customizations -> Rules"
