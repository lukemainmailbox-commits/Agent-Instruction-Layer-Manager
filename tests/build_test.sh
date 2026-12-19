#!/bin/sh
set -u

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PLATFORMS="cursor claude gemini chatgpt"
RULES="planning-work making-code-changes handling-edge-cases writing-unit-tests documenting-code"
PASSED=0
FAILED=0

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
  for rule in $RULES; do cp "$ROOT/$rule.md" "$P/"; done
}

build() { "$P/build.sh" "$@" > "$T/build.out" 2>&1; }

out_dir() { echo "$P/dist/luke-coding-harness-$1"; }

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

body_after_frontmatter() { awk 'body { print } /^---$/ && ++n == 2 { body = 1; getline }' "$1"; }

rules_installed() {
  for rule in $RULES; do
    cmp -s "$1/$rule$3" "$2/$rule$3" || return 1
  done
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
    check "$p README" test -f "$(out_dir "$p")/README.md"
    check "$p install.sh is executable" test -x "$(out_dir "$p")/install.sh"
    check "$p entry file" test -f "$(out_dir "$p")/$(entry_file "$p")"
  done
  for rule in $RULES; do
    check "cursor $rule" test -f "$(out_dir cursor)/.cursor/rules/$rule.mdc"
    check "claude $rule" test -f "$(out_dir claude)/.claude/rules/$rule.md"
    check "gemini $rule" test -f "$(out_dir gemini)/.agents/rules/$rule.md"
  done
}

test_cursor_rules_have_always_apply_frontmatter() {
  check "build succeeds" build cursor
  for rule in $RULES; do
    f="$(out_dir cursor)/.cursor/rules/$rule.mdc"
    check "$rule opens frontmatter" test "$(sed -n 1p "$f")" = "---"
    check "$rule alwaysApply" grep -qx 'alwaysApply: true' "$f"
    check "$rule description" grep -q '^description: .' "$f"
    body_after_frontmatter "$f" > "$T/body"
    check "$rule body matches source" cmp -s "$T/body" "$P/$rule.md"
  done
}

test_gemini_rules_have_always_on_trigger() {
  check "build succeeds" build gemini
  for rule in $RULES; do
    f="$(out_dir gemini)/.agents/rules/$rule.md"
    check "$rule opens frontmatter" test "$(sed -n 1p "$f")" = "---"
    check "$rule trigger" grep -qx 'trigger: always_on' "$f"
    check "$rule description" grep -q '^description: ".' "$f"
    body_after_frontmatter "$f" > "$T/body"
    check "$rule body matches source" cmp -s "$T/body" "$P/$rule.md"
  done
}

test_claude_rules_match_source() {
  check "build succeeds" build claude
  check "rules copied unchanged" rules_installed "$P" "$(out_dir claude)/.claude/rules" .md
}

test_index_lists_every_rule() {
  check "build succeeds" build cursor claude gemini
  for rule in $RULES; do
    check "cursor lists $rule" grep -qF "\`$rule.mdc\`" "$(out_dir cursor)/AGENTS.md"
    check "claude lists $rule" grep -qF "\`$rule.md\`" "$(out_dir claude)/CLAUDE.md"
    check "gemini lists $rule" grep -qF "\`$rule.md\`" "$(out_dir gemini)/AGENTS.md"
  done
}

test_chatgpt_combines_rules_with_demoted_headings() {
  check "build succeeds" build chatgpt
  f="$(out_dir chatgpt)/AGENTS.md"
  check "single H1" test "$(grep -c '^# ' "$f")" -eq 1
  check "no frontmatter" test "$(sed -n 1p "$f")" != "---"
  for rule in $RULES; do
    heading="$(sed -n 's/^# //p' "$P/$rule.md")"
    check "$rule section" grep -qx "## $heading" "$f"
    check "$rule body" grep -qF -- "$(sed -n 3p "$P/$rule.md")" "$f"
  done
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

test_missing_source_rule_fails_without_touching_dist() {
  check "first build succeeds" build claude
  touch "$(out_dir claude)/marker"
  rm "$P/handling-edge-cases.md"
  check "build fails" fails build claude
  check "error names rule" grep -q handling-edge-cases.md "$T/build.out"
  check "existing output untouched" test -f "$(out_dir claude)/marker"
}

test_rebuild_removes_stale_files() {
  check "first build succeeds" build cursor
  touch "$(out_dir cursor)/.cursor/rules/old-rule.mdc"
  check "rebuild succeeds" build cursor
  check "stale rule removed" test ! -e "$(out_dir cursor)/.cursor/rules/old-rule.mdc"
}

test_claude_global_install() {
  check "build succeeds" build claude
  check "install succeeds" run_install claude global
  check "CLAUDE.md installed" cmp -s "$(out_dir claude)/CLAUDE.md" "$T/home/.claude/CLAUDE.md"
  check "rules installed" rules_installed "$(out_dir claude)/.claude/rules" "$T/home/.claude/rules" .md
}

test_claude_workspace_install() {
  check "build succeeds" build claude
  mkdir "$T/app"
  check "install succeeds" run_install claude workspace "$T/app"
  check "CLAUDE.md installed" cmp -s "$(out_dir claude)/CLAUDE.md" "$T/app/CLAUDE.md"
  check "rules installed" rules_installed "$(out_dir claude)/.claude/rules" "$T/app/.claude/rules" .md
  check "global config untouched" test ! -e "$T/home/.claude"
}

test_gemini_global_install() {
  check "build succeeds" build gemini
  check "install succeeds" run_install gemini global
  check "AGENTS.md installed" cmp -s "$(out_dir gemini)/AGENTS.md" "$T/home/.gemini/AGENTS.md"
  check "rules installed" rules_installed "$(out_dir gemini)/.agents/rules" "$T/home/.gemini/config/rules" .md
}

test_gemini_workspace_install() {
  check "build succeeds" build gemini
  mkdir "$T/app"
  check "install succeeds" run_install gemini workspace "$T/app"
  check "AGENTS.md installed" cmp -s "$(out_dir gemini)/AGENTS.md" "$T/app/AGENTS.md"
  check "rules installed" rules_installed "$(out_dir gemini)/.agents/rules" "$T/app/.agents/rules" .md
}

test_cursor_workspace_install() {
  check "build succeeds" build cursor
  mkdir "$T/app"
  check "install succeeds" run_install cursor workspace "$T/app"
  check "AGENTS.md installed" cmp -s "$(out_dir cursor)/AGENTS.md" "$T/app/AGENTS.md"
  check "rules installed" rules_installed "$(out_dir cursor)/.cursor/rules" "$T/app/.cursor/rules" .mdc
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

for t in $(grep -o '^test_[a-z_]*' "$0"); do
  run "$t"
done

echo
echo "$PASSED passed, $FAILED failed"
[ "$FAILED" -eq 0 ]
