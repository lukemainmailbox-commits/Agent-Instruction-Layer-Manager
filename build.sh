#!/bin/sh
set -eu

ROOT="$(cd "$(dirname "$0")" && pwd)"
DIST="$ROOT/dist"
PLATFORMS="cursor claude gemini chatgpt"

usage() {
  cat <<EOF
Usage: $(basename "$0") [help | -h | --help | platform...]

Bundle all non-empty root *.md files (excluding README.md) into
platform-specific agent instruction layers under
dist/<platform>-agent-instruction-layer/.

Commands:
  help, -h, --help   Show this help message and exit

Platforms (default: all):
  cursor             AGENTS.md
  claude             CLAUDE.md
  gemini             AGENTS.md
  chatgpt            AGENTS.md

Examples:
  ./build.sh                 Build all platforms
  ./build.sh claude gemini   Build only Claude and Gemini
EOF
}

is_source_file() {
  [ -f "$1" ] && [ -s "$1" ] || return 1
  case "$(basename "$1")" in
    [Rr][Ee][Aa][Dd][Mm][Ee].[Mm][Dd]) return 1 ;;
  esac
}

entry_file() {
  case "$1" in
    claude) echo CLAUDE.md ;;
    *) echo AGENTS.md ;;
  esac
}

write_combined() {
  first=1
  for f in "$ROOT"/*.md; do
    is_source_file "$f" || continue
    if [ "$first" -eq 0 ]; then
      printf '\n---\n\n'
    fi
    first=0
    # Ensures a trailing newline so "---" cannot become a Setext heading; stdin avoids awk interpreting "=" or "-".
    awk '1' < "$f"
  done
}

build() {
  out="$DIST/$1-agent-instruction-layer"
  rm -rf "$out"
  mkdir -p "$out"
  cp "$ROOT/templates/$1/README.md" "$ROOT/templates/$1/install.sh" "$out/"
  chmod +x "$out/install.sh"
  write_combined > "$out/$(entry_file "$1")"
  echo "Built $out"
}

case "${1:-}" in
  help|-h|--help)
    if [ $# -gt 1 ]; then
      echo "help takes no additional arguments" >&2
      usage >&2
      exit 1
    fi
    usage
    exit 0
    ;;
esac

[ $# -gt 0 ] || set -- $PLATFORMS

for platform in "$@"; do
  case " $PLATFORMS " in
    *" $platform "*) ;;
    *) echo "unknown platform: $platform (expected one of: $PLATFORMS)" >&2; exit 1 ;;
  esac
done

has_source=0
for f in "$ROOT"/*.md; do
  if is_source_file "$f"; then
    has_source=1
    break
  fi
done
[ "$has_source" -eq 1 ] || { echo "no non-empty source markdown files found in $ROOT" >&2; exit 1; }

for platform in "$@"; do
  build "$platform"
done
