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
    copy_entry "$SRC/CLAUDE.md" "$DEST/CLAUDE.md"
    echo "Installed workspace rules into: $DEST/CLAUDE.md"
    ;;
  global)
    mkdir -p "$HOME/.claude"
    copy_entry "$SRC/CLAUDE.md" "$HOME/.claude/CLAUDE.md"
    echo "Installed global rules into: $HOME/.claude/CLAUDE.md"
    ;;
  *)
    echo "$USAGE" >&2
    exit 1
    ;;
esac

echo "Verify in Claude Code: run /context all (or /memory) in a session"
