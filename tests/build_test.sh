#!/bin/sh
set -u

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PLATFORMS="cursor claude gemini chatgpt"
PASSED=0
FAILED=0

usage() {
  cat <<EOF
Usage: $(basename "$0") [help | -h | --help]

Run the build.sh and platform installer test suite in isolated temp directories.

Commands:
  help, -h, --help   Show this help message and exit

Examples:
  ./tests/build_test.sh        Run all tests
  ./tests/build_test.sh help   Show this help message
EOF
}

check() {
  msg=$1
  shift
  "$@" || { echo "assertion failed: $msg"; exit 1; }
}

fails() { ! "$@"; }

setup() {
  P="$T/project"
  mkdir -p "$P" "$T/home"
  cp -R "$ROOT/build.sh" "$ROOT/templates" "$P/"
  for f in "$ROOT"/*.md; do
    [ -f "$f" ] && cp "$f" "$P/"
  done
}

build() { "$P/build.sh" "$@" > "$T/build.out" 2>&1; }

out_dir() { echo "$P/dist/$1-agent-instruction-layer"; }

entry_file() {
  case "$1" in
    claude) echo CLAUDE.md ;;
    *) echo AGENTS.md ;;
  esac
}

run_install() {
  platform=$1
  shift
  HOME="$T/home" CODEX_HOME= "$(out_dir "$platform")/install.sh" "$@" > "$T/install.out" 2>&1
}

no_backups() {
  for f in "$1".bak.*; do
    [ -e "$f" ] && return 1
  done
  return 0
}

test_builds_all_platforms_by_default() {
  check "build succeeds" build
  for p in $PLATFORMS; do
    d="$(out_dir "$p")"
    check "$p README" test -f "$d/README.md"
    check "$p install.sh is executable" test -x "$d/install.sh"
    check "$p entry file" test -f "$d/$(entry_file "$p")"
    check "$p has no .cursor dir" test ! -e "$d/.cursor"
    check "$p has no .claude dir" test ! -e "$d/.claude"
    check "$p has no .agents dir" test ! -e "$d/.agents"
  done
  for p in claude gemini chatgpt; do
    check "$p matches cursor bundle" cmp -s "$(out_dir cursor)/AGENTS.md" "$(out_dir "$p")/$(entry_file "$p")"
  done
}

test_combines_multiple_arbitrary_markdown_files() {
  rm "$P"/*.md
  printf '# Alpha\nFirst content.\n' > "$P/alpha.md"
  printf '# Notes\nMiddle content.\n' > "$P/my notes.md"
  printf '# Zeta\nLast content.\n' > "$P/zeta.md"
  printf '# Alpha\nFirst content.\n\n---\n\n# Notes\nMiddle content.\n\n---\n\n# Zeta\nLast content.\n' > "$T/expected"

  check "build succeeds" build
  for p in $PLATFORMS; do
    check "$p combined output matches expected" cmp -s "$T/expected" "$(out_dir "$p")/$(entry_file "$p")"
  done
}

test_bundles_single_markdown_file() {
  rm "$P"/*.md
  printf '# Only File\nJust one rule.\n' > "$P/only-file.md"

  check "build succeeds" build
  for p in $PLATFORMS; do
    check "$p matches single file verbatim" cmp -s "$P/only-file.md" "$(out_dir "$p")/$(entry_file "$p")"
    check "$p has no separator" fails grep -qx -- '---' "$(out_dir "$p")/$(entry_file "$p")"
  done
}

test_excludes_readme_md() {
  rm "$P"/*.md
  printf '# Keep\nIncluded content.\n' > "$P/keep.md"
  printf '# Repo Readme\nShould be excluded.\n' > "$P/README.md"

  check "build succeeds with README.md" build claude
  check "README.md excluded" fails grep -q 'Repo Readme' "$(out_dir claude)/CLAUDE.md"
  check "keep.md included" cmp -s "$P/keep.md" "$(out_dir claude)/CLAUDE.md"

  rm "$P/README.md"
  printf '# Lower Readme\nShould also be excluded.\n' > "$P/readme.md"

  check "build succeeds with readme.md" build claude
  check "readme.md excluded" fails grep -q 'Lower Readme' "$(out_dir claude)/CLAUDE.md"
  check "keep.md still included" cmp -s "$P/keep.md" "$(out_dir claude)/CLAUDE.md"
}

test_handles_missing_trailing_newline() {
  rm "$P"/*.md
  printf '# First\nbody' > "$P/a.md"
  printf '# Second\nbody\n' > "$P/b.md"
  printf '# First\nbody\n\n---\n\n# Second\nbody\n' > "$T/expected"

  check "build succeeds" build cursor
  check "output separates files cleanly" cmp -s "$T/expected" "$(out_dir cursor)/AGENTS.md"
}

test_ignores_empty_files_and_non_md_entries() {
  rm "$P"/*.md
  printf '# Valid\nReal content.\n' > "$P/valid.md"
  : > "$P/empty.md"
  printf 'Ignore me.\n' > "$P/notes.txt"
  mkdir "$P/folder.md"

  check "build succeeds" build claude
  check "only valid.md included" cmp -s "$P/valid.md" "$(out_dir claude)/CLAUDE.md"
}

test_fails_when_no_source_markdown_files_without_touching_dist() {
  check "first build succeeds" build claude
  touch "$(out_dir claude)/marker"
  rm "$P"/*.md
  check "build fails" fails build claude
  check "error explains missing source" grep -qi 'no .*markdown' "$T/build.out"
  check "existing output untouched" test -f "$(out_dir claude)/marker"
}

test_fails_when_only_readme_or_empty_md_exist() {
  check "first build succeeds" build claude
  touch "$(out_dir claude)/marker"
  rm "$P"/*.md
  printf '# Repo Readme\nIgnored.\n' > "$P/README.md"
  : > "$P/blank.md"
  check "build fails" fails build claude
  check "error explains missing source" grep -qi 'no .*markdown' "$T/build.out"
  check "existing output untouched" test -f "$(out_dir claude)/marker"
}

test_builds_only_requested_platforms() {
  check "build succeeds" build claude gemini
  check "claude built" test -d "$(out_dir claude)"
  check "gemini built" test -d "$(out_dir gemini)"
  check "cursor not built" test ! -e "$(out_dir cursor)"
  check "chatgpt not built" test ! -e "$(out_dir chatgpt)"
}

test_unknown_platform_fails_without_touching_dist() {
  check "first build succeeds" build claude
  touch "$(out_dir claude)/marker"
  check "build fails" fails build claude bogus
  check "error names platform" grep -q bogus "$T/build.out"
  check "existing output untouched" test -f "$(out_dir claude)/marker"
}

test_rebuild_removes_stale_files() {
  check "first build succeeds" build cursor
  mkdir -p "$(out_dir cursor)/.cursor/rules"
  touch "$(out_dir cursor)/.cursor/rules/old-rule.mdc"
  check "rebuild succeeds" build cursor
  check "stale .cursor dir removed" test ! -e "$(out_dir cursor)/.cursor"
}

test_claude_global_install() {
  check "build succeeds" build claude
  check "install succeeds" run_install claude global
  check "CLAUDE.md installed" cmp -s "$(out_dir claude)/CLAUDE.md" "$T/home/.claude/CLAUDE.md"
  check "no rules dir created" test ! -e "$T/home/.claude/rules"
}

test_claude_workspace_install() {
  check "build succeeds" build claude
  mkdir "$T/app"
  check "install succeeds" run_install claude workspace "$T/app"
  check "CLAUDE.md installed" cmp -s "$(out_dir claude)/CLAUDE.md" "$T/app/CLAUDE.md"
  check "no .claude dir created" test ! -e "$T/app/.claude"
  check "global config untouched" test ! -e "$T/home/.claude"
}

test_gemini_global_install() {
  check "build succeeds" build gemini
  check "install succeeds" run_install gemini global
  check "AGENTS.md installed" cmp -s "$(out_dir gemini)/AGENTS.md" "$T/home/.gemini/AGENTS.md"
  check "no config dir created" test ! -e "$T/home/.gemini/config"
}

test_gemini_workspace_install() {
  check "build succeeds" build gemini
  mkdir "$T/app"
  check "install succeeds" run_install gemini workspace "$T/app"
  check "AGENTS.md installed" cmp -s "$(out_dir gemini)/AGENTS.md" "$T/app/AGENTS.md"
  check "no .agents dir created" test ! -e "$T/app/.agents"
}

test_cursor_workspace_install() {
  check "build succeeds" build cursor
  mkdir "$T/app"
  check "install succeeds" run_install cursor workspace "$T/app"
  check "AGENTS.md installed" cmp -s "$(out_dir cursor)/AGENTS.md" "$T/app/AGENTS.md"
  check "no .cursor dir created" test ! -e "$T/app/.cursor"
}

test_cursor_global_prints_instructions_only() {
  check "build succeeds" build cursor
  check "install succeeds" run_install cursor global
  check "points to AGENTS.md" grep -qF "$(out_dir cursor)/AGENTS.md" "$T/install.out"
  check "nothing written to home" test -z "$(ls -A "$T/home")"
}

test_chatgpt_global_install_defaults_to_codex_home() {
  check "build succeeds" build chatgpt
  check "install succeeds" run_install chatgpt global
  check "AGENTS.md installed" cmp -s "$(out_dir chatgpt)/AGENTS.md" "$T/home/.codex/AGENTS.md"
  check "explains ChatGPT app" grep -q "ChatGPT app" "$T/install.out"
}

test_chatgpt_global_install_honours_codex_home() {
  check "build succeeds" build chatgpt
  check "install succeeds" env HOME="$T/home" CODEX_HOME="$T/codex" "$(out_dir chatgpt)/install.sh" global
  check "AGENTS.md installed" cmp -s "$(out_dir chatgpt)/AGENTS.md" "$T/codex/AGENTS.md"
  check "default location unused" test ! -e "$T/home/.codex"
}

test_chatgpt_workspace_install() {
  check "build succeeds" build chatgpt
  mkdir "$T/app"
  check "install succeeds" run_install chatgpt workspace "$T/app"
  check "AGENTS.md installed" cmp -s "$(out_dir chatgpt)/AGENTS.md" "$T/app/AGENTS.md"
}

test_installers_reject_missing_mode() {
  check "build succeeds" build
  for p in $PLATFORMS; do
    check "$p fails" fails run_install "$p"
    check "$p prints usage" grep -q usage "$T/install.out"
  done
}

test_installers_reject_workspace_without_path() {
  check "build succeeds" build
  for p in $PLATFORMS; do
    check "$p fails" fails run_install "$p" workspace
  done
}

test_installers_reject_missing_workspace_dir() {
  check "build succeeds" build
  for p in $PLATFORMS; do
    check "$p fails" fails run_install "$p" workspace "$T/missing"
    check "$p does not create it" test ! -e "$T/missing"
  done
}

test_existing_entry_file_is_backed_up() {
  check "build succeeds" build
  for p in $PLATFORMS; do
    entry="$(entry_file "$p")"
    mkdir "$T/app-$p"
    echo "my own rules" > "$T/app-$p/$entry"
    check "$p install succeeds" run_install "$p" workspace "$T/app-$p"
    check "$p backup keeps original" grep -qx "my own rules" "$T/app-$p/$entry".bak.*
    check "$p entry replaced" cmp -s "$(out_dir "$p")/$entry" "$T/app-$p/$entry"
  done

  mkdir -p "$T/home/.claude"
  echo "my own rules" > "$T/home/.claude/CLAUDE.md"
  check "claude global install succeeds" run_install claude global
  check "claude global backup keeps original" grep -qx "my own rules" "$T/home/.claude/CLAUDE.md".bak.*
}

test_identical_entry_file_is_not_backed_up() {
  check "build succeeds" build
  for p in $PLATFORMS; do
    mkdir "$T/app-$p"
    check "$p first install succeeds" run_install "$p" workspace "$T/app-$p"
    check "$p reinstall succeeds" run_install "$p" workspace "$T/app-$p"
    check "$p no backup" no_backups "$T/app-$p/$(entry_file "$p")"
  done
}

test_help_command_prints_usage_without_building() {
  rm "$P"/*.md
  for arg in help -h --help; do
    check "$arg succeeds" build "$arg"
    check "$arg prints usage" grep -q '^Usage:' "$T/build.out"
    check "$arg documents output dir" grep -q 'dist/<platform>-agent-instruction-layer/' "$T/build.out"
    for p in $PLATFORMS; do
      check "$arg lists $p" grep -q "$p" "$T/build.out"
    done
    check "$arg does not create dist" test ! -e "$P/dist"
  done
}

test_help_rejects_extra_arguments() {
  mkdir -p "$P/dist"
  touch "$P/dist/marker"
  check "help with extra arg fails" fails build help claude
  check "prints usage on failure" grep -q '^Usage:' "$T/build.out"
  check "existing dist untouched" test -f "$P/dist/marker"
}

test_runner_help_prints_usage() {
  for arg in help -h --help; do
    check "$arg succeeds" "$ROOT/tests/build_test.sh" "$arg" > "$T/runner.out" 2>&1
    check "$arg prints usage" grep -q '^Usage:' "$T/runner.out"
    check "$arg does not run tests" fails grep -q '^ok ' "$T/runner.out"
  done
}

test_runner_rejects_invalid_arguments() {
  check "help with extra arg fails" fails "$ROOT/tests/build_test.sh" help extra > "$T/runner.out" 2>&1
  check "help extra prints usage" grep -q '^Usage:' "$T/runner.out"
  check "unknown arg fails" fails "$ROOT/tests/build_test.sh" bogus > "$T/runner.out" 2>&1
  check "unknown arg named in error" grep -q 'bogus' "$T/runner.out"
  check "unknown arg prints usage" grep -q '^Usage:' "$T/runner.out"
}

run() {
  T="$(mktemp -d)"
  setup
  if (cd "$T" && "$1") > "$T.log" 2>&1; then
    PASSED=$((PASSED + 1))
    echo "ok   $1"
  else
    FAILED=$((FAILED + 1))
    echo "FAIL $1"
    sed 's/^/     /' "$T.log"
  fi
  rm -rf "$T" "$T.log"
}

if [ $# -gt 0 ]; then
  case "$1" in
    help|-h|--help)
      if [ $# -gt 1 ]; then
        echo "help takes no additional arguments" >&2
        usage >&2
        exit 1
      fi
      usage
      exit 0
      ;;
    *)
      echo "unknown argument: $1" >&2
      usage >&2
      exit 1
      ;;
  esac
fi

for t in $(grep -o '^test_[a-z_]*' "$0"); do
  run "$t"
done

echo
echo "$PASSED passed, $FAILED failed"
[ "$FAILED" -eq 0 ]
