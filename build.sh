#!/bin/sh
set -eu

ROOT="$(cd "$(dirname "$0")" && pwd)"
DIST="$ROOT/dist"
PLATFORMS="cursor claude gemini chatgpt"
RULES="planning-work making-code-changes handling-edge-cases writing-unit-tests documenting-code"

TITLE="# Luke's Coding Harness"
INTRO="These are Luke's general coding rules. They apply to every project, in every language, unless a project-specific rule says otherwise — project rules win where they conflict."
IN_SHORT="In short: read before editing, make the smallest change that properly solves the problem, follow the codebase's existing patterns, test the behaviour you change, and keep code and comments succinct. If expected behaviour is unclear, ask rather than guessing."

description() {
  case "$1" in
    planning-work) echo "Planning work and naming plan files" ;;
    making-code-changes) echo "Making code changes" ;;
    handling-edge-cases) echo "Handling edge cases in new or modified logic" ;;
    writing-unit-tests) echo "Writing unit tests" ;;
    documenting-code) echo "Documenting code" ;;
  esac
}

summary() {
  case "$1" in
    planning-work) echo "plan non-trivial work first; how to name and write plan files" ;;
    making-code-changes) echo "defensive but succinct code, smallest proper change, no file header comments" ;;
    handling-edge-cases) echo "handle realistic edge cases; never build for spurious ones" ;;
    writing-unit-tests) echo "happy + sad path tests; Luke runs tests himself, so never run them, just say which files they're in" ;;
    documenting-code) echo "minimal comments that explain intent/why, never what the code already says" ;;
  esac
}

frontmatter() {
  case "$1" in
    cursor) printf -- '---\ndescription: %s\nalwaysApply: true\n---\n\n' "$(description "$2")" ;;
    gemini) printf -- '---\ntrigger: always_on\ndescription: "%s"\n---\n\n' "$(description "$2")" ;;
  esac
}

# Args: platform, output rules dir, file extension.
write_rules() {
  mkdir -p "$2"
  for rule in $RULES; do
    { frontmatter "$1" "$rule"; cat "$ROOT/$rule.md"; } > "$2/$rule$3"
  done
}

# Args: rules dir (relative to the install root), file extension, how the rules load.
write_index() {
  printf '%s\n\n%s\n\nThe detailed rules live in `%s/` and %s:\n\n' "$TITLE" "$INTRO" "$1" "$3"
  for rule in $RULES; do
    printf -- '- `%s%s` — %s\n' "$rule" "$2" "$(summary "$rule")"
  done
  printf '\n%s\n' "$IN_SHORT"
}

# Demotes each rule's headings one level so the combined file has a single H1.
write_combined() {
  printf '%s\n\n%s\n\n%s\n' "$TITLE" "$INTRO" "$IN_SHORT"
  for rule in $RULES; do
    printf '\n'
    sed 's/^#/##/' "$ROOT/$rule.md"
  done
}

build() {
  out="$DIST/luke-coding-harness-$1"
  rm -rf "$out"
  mkdir -p "$out"
  cp "$ROOT/templates/$1/README.md" "$ROOT/templates/$1/install.sh" "$out/"
  chmod +x "$out/install.sh"

  case "$1" in
    cursor)
      write_rules cursor "$out/.cursor/rules" .mdc
      write_index .cursor/rules .mdc "are always applied" > "$out/AGENTS.md"
      ;;
    claude)
      write_rules claude "$out/.claude/rules" .md
      write_index .claude/rules .md "load at the start of every session" > "$out/CLAUDE.md"
      ;;
    gemini)
      write_rules gemini "$out/.agents/rules" .md
      write_index .agents/rules .md "are always on" > "$out/AGENTS.md"
      ;;
    chatgpt)
      write_combined > "$out/AGENTS.md"
      ;;
  esac

  echo "Built $out"
}

[ $# -gt 0 ] || set -- $PLATFORMS

for platform in "$@"; do
  case " $PLATFORMS " in
    *" $platform "*) ;;
    *) echo "unknown platform: $platform (expected one of: $PLATFORMS)" >&2; exit 1 ;;
  esac
done

for rule in $RULES; do
  [ -f "$ROOT/$rule.md" ] || { echo "missing source rule: $rule.md" >&2; exit 1; }
done

for platform in "$@"; do
  build "$platform"
done
