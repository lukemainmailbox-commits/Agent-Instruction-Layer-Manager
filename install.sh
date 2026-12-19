#!/bin/sh
set -eu

ROOT="$(cd "$(dirname "$0")" && pwd)"
DIST="$ROOT/dist"
PLATFORMS="cursor claude gemini chatgpt"

usage() {
  cat <<EOF
Usage: $(basename "$0") <platform... | all> <global | workspace <path>>
       $(basename "$0") <help | -h | --help>

Run one or more built platform installers under
dist/<platform>-agent-instruction-layer/install.sh.
Run ./build.sh first to generate dist/.

Commands:
  help, -h, --help   Show this help message and exit

Platforms:
  cursor             Cursor (AGENTS.md)
  claude             Claude Code (CLAUDE.md)
  gemini             Google Antigravity (AGENTS.md)
  chatgpt            ChatGPT / Codex (AGENTS.md)
  all                All platforms

Modes:
  global             Install into each platform's global config
  workspace <path>   Install into an existing project directory

Examples:
  ./install.sh claude global
  ./install.sh claude gemini workspace /path/to/project
  ./install.sh all global
EOF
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

if [ $# -eq 0 ]; then
  usage >&2
  exit 1
fi

selected=""
saw_all=0
MODE=""

while [ $# -gt 0 ]; do
  case "$1" in
    global|workspace)
      MODE="$1"
      shift
      break
      ;;
    all)
      if [ -n "$selected" ] || [ "$saw_all" -eq 1 ]; then
        echo "cannot combine 'all' with other platforms" >&2
        usage >&2
        exit 1
      fi
      saw_all=1
      ;;
    *)
      case " $PLATFORMS " in
        *" $1 "*)
          if [ "$saw_all" -eq 1 ]; then
            echo "cannot combine 'all' with other platforms" >&2
            usage >&2
            exit 1
          fi
          case " $selected " in
            *" $1 "*) ;;
            *) selected="${selected:+$selected }$1" ;;
          esac
          ;;
        *)
          echo "unknown platform or mode: $1 (expected platforms: $PLATFORMS, all; or mode: global, workspace)" >&2
          usage >&2
          exit 1
          ;;
      esac
      ;;
  esac
  shift
done

[ "$saw_all" -eq 1 ] && selected="$PLATFORMS"

if [ -z "$selected" ]; then
  echo "missing platform (expected one or more of: $PLATFORMS, or all)" >&2
  usage >&2
  exit 1
fi

if [ -z "$MODE" ]; then
  echo "missing mode (expected: global or workspace <path>)" >&2
  usage >&2
  exit 1
fi

DEST=""
case "$MODE" in
  global)
    if [ $# -ne 0 ]; then
      echo "global takes no additional arguments" >&2
      usage >&2
      exit 1
    fi
    ;;
  workspace)
    if [ $# -eq 0 ]; then
      echo "workspace requires a target directory" >&2
      usage >&2
      exit 1
    fi
    if [ $# -gt 1 ]; then
      echo "workspace takes a single target directory" >&2
      usage >&2
      exit 1
    fi
    DEST="$1"
    [ -d "$DEST" ] || { echo "not a directory: $DEST" >&2; exit 1; }
    ;;
esac

for platform in $selected; do
  installer="$DIST/$platform-agent-instruction-layer/install.sh"
  if [ ! -f "$installer" ]; then
    echo "missing installer for $platform: $installer (run ./build.sh first)" >&2
    exit 1
  fi
  if [ ! -x "$installer" ]; then
    echo "installer is not executable: $installer (run ./build.sh to rebuild)" >&2
    exit 1
  fi
done

first=1
for platform in $selected; do
  if [ "$first" -eq 0 ]; then
    echo
  fi
  first=0
  echo "==> $platform"
  installer="$DIST/$platform-agent-instruction-layer/install.sh"
  if [ "$MODE" = "workspace" ]; then
    "$installer" workspace "$DEST"
  else
    "$installer" global
  fi
done
