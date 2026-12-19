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
    mkdir -p "$DEST/.cursor/rules"
    copy_entry "$SRC/AGENTS.md" "$DEST/AGENTS.md"
    cp "$SRC/.cursor/rules/"*.mdc "$DEST/.cursor/rules/"
    echo "Installed workspace rules into: $DEST"
    echo "Rules installed:"
    for f in "$SRC/.cursor/rules/"*.mdc; do echo "  - $(basename "$f")"; done
    echo "Verify in Cursor: Customize -> Rules"
    ;;
  global)
    # Cursor keeps global rules in its settings, not on disk, so they can only be pasted in.
    echo "Cursor global rules are User Rules, set in the UI (no global folder):"
    echo "  1. Open Customize -> Rules -> User Rules"
    echo "  2. Paste the contents of: $SRC/AGENTS.md"
    ;;
  *)
    echo "$USAGE" >&2
    exit 1
    ;;
esac
