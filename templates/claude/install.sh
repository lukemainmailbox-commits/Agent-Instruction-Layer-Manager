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
    mkdir -p "$DEST/.claude/rules"
    copy_entry "$SRC/CLAUDE.md" "$DEST/CLAUDE.md"
    cp "$SRC/.claude/rules/"*.md "$DEST/.claude/rules/"
    echo "Installed workspace rules into: $DEST"
    ;;
  global)
    mkdir -p "$HOME/.claude/rules"
    copy_entry "$SRC/CLAUDE.md" "$HOME/.claude/CLAUDE.md"
    cp "$SRC/.claude/rules/"*.md "$HOME/.claude/rules/"
    echo "Installed global rules into: $HOME/.claude"
    ;;
  *)
    echo "$USAGE" >&2
    exit 1
    ;;
esac

echo "Rules installed:"
for f in "$SRC/.claude/rules/"*.md; do echo "  - $(basename "$f")"; done
echo "Verify in Claude Code: run /context all (or /memory) in a session"
