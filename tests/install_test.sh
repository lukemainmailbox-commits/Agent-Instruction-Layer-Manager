#!/bin/sh
set -u

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PLATFORMS="cursor claude gemini chatgpt"
PASSED=0
FAILED=0

usage() {
  cat <<EOF
Usage: $(basename "$0") [help | -h | --help]

Run the root install.sh test suite in isolated temp directories.

Commands:
  help, -h, --help   Show this help message and exit

Examples:
  ./tests/install_test.sh        Run all tests
  ./tests/install_test.sh help   Show this help message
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
  cp -R "$ROOT/build.sh" "$ROOT/install.sh" "$ROOT/templates" "$P/"
  for f in "$ROOT"/*.md; do
    [ -f "$f" ] && cp "$f" "$P/"
  done
}

build() { "$P/build.sh" "$@" > "$T/build.out" 2>&1; }

out_dir() { echo "$P/dist/$1-agent-instruction-layer"; }

run_root_install() {
  HOME="$T/home" CODEX_HOME= "$P/install.sh" "$@" > "$T/install.out" 2>&1
}

no_backups() {
  for f in "$1".bak.*; do
    [ -e "$f" ] && return 1
  done
  return 0
}

test_installs_single_platform_global() {
  check "build succeeds" build

  check "claude install succeeds" run_root_install claude global
  check "CLAUDE.md installed" cmp -s "$(out_dir claude)/CLAUDE.md" "$T/home/.claude/CLAUDE.md"

  check "gemini install succeeds" run_root_install gemini global
  check "gemini AGENTS.md installed" cmp -s "$(out_dir gemini)/AGENTS.md" "$T/home/.gemini/AGENTS.md"

  check "chatgpt default install succeeds" run_root_install chatgpt global
  check "chatgpt default AGENTS.md installed" cmp -s "$(out_dir chatgpt)/AGENTS.md" "$T/home/.codex/AGENTS.md"

  check "chatgpt custom CODEX_HOME succeeds" env HOME="$T/home" CODEX_HOME="$T/codex" "$P/install.sh" chatgpt global > "$T/install.out" 2>&1
  check "chatgpt custom AGENTS.md installed" cmp -s "$(out_dir chatgpt)/AGENTS.md" "$T/codex/AGENTS.md"

  rm -rf "$T/home" && mkdir "$T/home"
  check "cursor global succeeds" run_root_install cursor global
  check "cursor prints AGENTS.md path" grep -qF "$(out_dir cursor)/AGENTS.md" "$T/install.out"
  check "cursor writes nothing to home" test -z "$(ls -A "$T/home")"
}

test_installs_single_platform_workspace() {
  check "build succeeds" build
  mkdir "$T/app" "$T/my app" "$T/rel-app"

  check "claude workspace succeeds" run_root_install claude workspace "$T/app"
  check "CLAUDE.md installed" cmp -s "$(out_dir claude)/CLAUDE.md" "$T/app/CLAUDE.md"

  check "cursor workspace with spaces succeeds" run_root_install cursor workspace "$T/my app"
  check "cursor AGENTS.md installed" cmp -s "$(out_dir cursor)/AGENTS.md" "$T/my app/AGENTS.md"

  check "relative workspace succeeds" run_root_install gemini workspace rel-app
  check "gemini AGENTS.md installed" cmp -s "$(out_dir gemini)/AGENTS.md" "$T/rel-app/AGENTS.md"
  check "global config untouched" test -z "$(ls -A "$T/home")"
}

test_installs_multiple_platforms_global() {
  check "build succeeds" build
  check "install succeeds" run_root_install claude gemini global
  check "CLAUDE.md installed" cmp -s "$(out_dir claude)/CLAUDE.md" "$T/home/.claude/CLAUDE.md"
  check "gemini AGENTS.md installed" cmp -s "$(out_dir gemini)/AGENTS.md" "$T/home/.gemini/AGENTS.md"
  check "codex untouched" test ! -e "$T/home/.codex"
}

test_installs_multiple_platforms_workspace() {
  check "build succeeds" build
  mkdir "$T/app"
  check "install succeeds" run_root_install claude cursor workspace "$T/app"
  check "CLAUDE.md installed" cmp -s "$(out_dir claude)/CLAUDE.md" "$T/app/CLAUDE.md"
  check "AGENTS.md installed" cmp -s "$(out_dir cursor)/AGENTS.md" "$T/app/AGENTS.md"
}

test_installs_all_platforms_global() {
  check "build succeeds" build
  check "install succeeds" run_root_install all global
  check "CLAUDE.md installed" cmp -s "$(out_dir claude)/CLAUDE.md" "$T/home/.claude/CLAUDE.md"
  check "gemini AGENTS.md installed" cmp -s "$(out_dir gemini)/AGENTS.md" "$T/home/.gemini/AGENTS.md"
  check "codex AGENTS.md installed" cmp -s "$(out_dir chatgpt)/AGENTS.md" "$T/home/.codex/AGENTS.md"
  check "cursor instructions printed" grep -qF "$(out_dir cursor)/AGENTS.md" "$T/install.out"
}

test_installs_all_platforms_workspace() {
  check "build succeeds" build
  mkdir "$T/app"
  check "install succeeds" run_root_install all workspace "$T/app"
  check "CLAUDE.md installed" cmp -s "$(out_dir claude)/CLAUDE.md" "$T/app/CLAUDE.md"
  check "AGENTS.md installed" cmp -s "$(out_dir cursor)/AGENTS.md" "$T/app/AGENTS.md"
  check "no CLAUDE.md backup" no_backups "$T/app/CLAUDE.md"
  check "no AGENTS.md backup" no_backups "$T/app/AGENTS.md"
}

test_deduplicates_repeated_platforms() {
  check "build succeeds" build
  check "install succeeds" run_root_install claude claude global
  check "CLAUDE.md installed" cmp -s "$(out_dir claude)/CLAUDE.md" "$T/home/.claude/CLAUDE.md"
  check "claude ran once" test "$(grep -c '^==> claude$' "$T/install.out")" -eq 1
}

test_help_command_prints_usage() {
  for arg in help -h --help; do
    check "$arg succeeds without dist" run_root_install "$arg"
    check "$arg prints usage" grep -q '^Usage:' "$T/install.out"
    for p in $PLATFORMS all; do
      check "$arg lists $p" grep -q "$p" "$T/install.out"
    done
    check "$arg writes nothing to home" test -z "$(ls -A "$T/home")"
  done
}

test_rejects_no_arguments() {
  check "fails with no args" fails run_root_install
  check "prints usage" grep -q '^Usage:' "$T/install.out"
}

test_rejects_missing_platform() {
  check "build succeeds" build
  mkdir "$T/app"
  check "global without platform fails" fails run_root_install global
  check "global error mentions platform" grep -qi 'platform' "$T/install.out"
  check "workspace without platform fails" fails run_root_install workspace "$T/app"
  check "workspace error mentions platform" grep -qi 'platform' "$T/install.out"
  check "nothing installed" test -z "$(ls -A "$T/home")"
  check "workspace untouched" test -z "$(ls -A "$T/app")"
}

test_rejects_missing_mode() {
  check "build succeeds" build
  for arg in claude all; do
    check "$arg without mode fails" fails run_root_install "$arg"
    check "$arg error mentions mode" grep -qi 'mode' "$T/install.out"
  done
  check "nothing installed" test -z "$(ls -A "$T/home")"
}

test_rejects_unknown_platform_or_mode() {
  check "build succeeds" build
  check "unknown platform fails" fails run_root_install bogus global
  check "names bogus platform" grep -q 'bogus' "$T/install.out"
  check "unknown mode fails" fails run_root_install claude bogus
  check "names bogus mode" grep -q 'bogus' "$T/install.out"
  check "nothing installed" test -z "$(ls -A "$T/home")"
}

test_rejects_combining_all_with_platforms() {
  check "build succeeds" build
  check "all before claude fails" fails run_root_install all claude global
  check "claude before all fails" fails run_root_install claude all global
  check "repeated all fails" fails run_root_install all all global
  check "error explains conflict" grep -qi 'all' "$T/install.out"
  check "nothing installed" test -z "$(ls -A "$T/home")"
}

test_rejects_extra_arguments() {
  check "build succeeds" build
  mkdir "$T/app"
  check "global extra arg fails" fails run_root_install claude global extra
  check "workspace extra arg fails" fails run_root_install claude workspace "$T/app" extra
  check "help extra arg fails" fails run_root_install help claude
  check "nothing installed" test -z "$(ls -A "$T/home")"
  check "workspace untouched" test -z "$(ls -A "$T/app")"
}

test_rejects_workspace_without_path() {
  check "build succeeds" build
  check "fails without path" fails run_root_install claude workspace
  check "prints usage" grep -q '^Usage:' "$T/install.out"
}

test_rejects_missing_workspace_dir() {
  check "build succeeds" build
  check "fails on missing dir" fails run_root_install claude gemini workspace "$T/missing"
  check "does not create dir" test ! -e "$T/missing"
  check "global config untouched" test -z "$(ls -A "$T/home")"
}

test_fails_when_dist_not_built_without_partial_install() {
  check "fails when dist missing" fails run_root_install claude global
  check "tells user to run build.sh" grep -q 'build.sh' "$T/install.out"
  check "nothing installed" test -z "$(ls -A "$T/home")"

  check "build claude only" build claude
  check "fails when gemini missing" fails run_root_install claude gemini global
  check "error names gemini" grep -q 'gemini' "$T/install.out"
  check "error mentions build.sh" grep -q 'build.sh' "$T/install.out"
  check "claude not partially installed" test ! -e "$T/home/.claude"
}

test_fails_when_platform_installer_not_executable() {
  check "build claude" build claude
  chmod -x "$(out_dir claude)/install.sh"
  check "fails when not executable" fails run_root_install claude global
  check "error explains not executable" grep -qi 'not executable' "$T/install.out"
  check "claude not installed" test ! -e "$T/home/.claude"
}

test_runner_help_prints_usage() {
  for arg in help -h --help; do
    check "$arg succeeds" "$ROOT/tests/install_test.sh" "$arg" > "$T/runner.out" 2>&1
    check "$arg prints usage" grep -q '^Usage:' "$T/runner.out"
    check "$arg does not run tests" fails grep -q '^ok ' "$T/runner.out"
  done
}

test_runner_rejects_invalid_arguments() {
  check "help with extra arg fails" fails "$ROOT/tests/install_test.sh" help extra > "$T/runner.out" 2>&1
  check "help extra prints usage" grep -q '^Usage:' "$T/runner.out"
  check "unknown arg fails" fails "$ROOT/tests/install_test.sh" bogus > "$T/runner.out" 2>&1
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
