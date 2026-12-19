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
    echo "Installed Codex workspace rules into: $DEST/AGENTS.md"
    ;;
  global)
    CODEX_DIR="${CODEX_HOME:-$HOME/.codex}"
    mkdir -p "$CODEX_DIR"
    copy_entry "$SRC/AGENTS.md" "$CODEX_DIR/AGENTS.md"
    echo "Installed Codex global rules into: $CODEX_DIR/AGENTS.md"
    echo
    echo "The ChatGPT app has no local config. To use these rules there, paste the contents of:"
    echo "  $SRC/AGENTS.md"
    echo "into a Project's instructions (or upload it as a Project file) — see README.md."
    ;;
  *)
    echo "$USAGE" >&2
    exit 1
    ;;
esac

echo "Verify in Codex: ask \"What instructions are you following?\" in a new session"
