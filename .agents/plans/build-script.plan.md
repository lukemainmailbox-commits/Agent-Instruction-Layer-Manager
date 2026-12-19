# Build script for platform install folders

## Goal

Add a `build.sh` that turns the platform-agnostic source rules at the project root into ready-to-install folders for Cursor, Claude Code, Gemini (Antigravity), and ChatGPT (Codex CLI + ChatGPT app). Each folder contains an `install.sh` that installs the rules into that platform's global config (or into a single project).

## Scope

In scope:

- `build.sh` at the project root.
- `templates/<platform>/` holding the hand-written, platform-specific files (`README.md`, `install.sh`) that the build copies in.
- Generated output in `dist/luke-coding-harness-<platform>/`, laid out like the existing example folders.
- Tests for `build.sh` and the four `install.sh` scripts.

Out of scope:

- Zip files.
- The existing `luke-coding-harness-*` example folders and zips at the root — left untouched.
- Any change to the source rule content.

## Output layout

| Platform | Folder | Entry file | Rules | Global install target |
| --- | --- | --- | --- | --- |
| Cursor | `dist/luke-coding-harness-cursor/` | `AGENTS.md` (index) | `.cursor/rules/*.mdc` — `description` + `alwaysApply: true` frontmatter | None — Cursor User Rules are UI-only; `install.sh global` prints instructions |
| Claude Code | `dist/luke-coding-harness-claude/` | `CLAUDE.md` (index) | `.claude/rules/*.md` — no frontmatter | `~/.claude/CLAUDE.md`, `~/.claude/rules/` |
| Gemini (Antigravity) | `dist/luke-coding-harness-gemini/` | `AGENTS.md` (index) | `.agents/rules/*.md` — `trigger: always_on` + `description` frontmatter | `~/.gemini/AGENTS.md`, `~/.gemini/config/rules/` |
| ChatGPT | `dist/luke-coding-harness-chatgpt/` | `AGENTS.md` (all rules combined, headings demoted one level) | — (Codex has no rules folder) | `${CODEX_HOME:-~/.codex}/AGENTS.md`; the same file is paste-ready for ChatGPT Project instructions, which `install.sh global` explains |

Each `install.sh` supports `workspace /path/to/project` and `global`, as in the examples.

## Design decisions

- **Rule list and metadata live in `build.sh`.** The rule order, each rule's frontmatter `description`, and its one-line index summary are listed once in `build.sh`. An explicit list (rather than `*.md`) keeps unrelated root Markdown out of the build.
- **Entry files are generated**, so the index always matches the rules being shipped. READMEs and installers are static templates since they're mostly platform prose.
- **Clean rebuilds.** Each platform folder is deleted and regenerated, so renamed or removed rules don't linger.
- **Validate before deleting anything.** Unknown platform names or missing source rules fail the build before any output is touched.
- **Installers don't clobber existing entry files.** If `CLAUDE.md` / `AGENTS.md` already exists at the destination and differs, it's backed up to `<file>.bak.<timestamp>` first — `~/.claude/CLAUDE.md` and project `AGENTS.md` files commonly hold the user's own instructions. Rule files are harness-owned and are overwritten.
- **Workspace installs require an existing directory**, so a mistyped path fails instead of silently creating a new folder.
- READMEs are adapted from the examples: "Source" sections updated to describe the build, the Claude plan path now follows the source (`.agents/plans/`), and file header comments dropped from the installers.

## Steps

1. Write `templates/{cursor,claude,gemini,chatgpt}/install.sh`.
2. Write `templates/{cursor,claude,gemini,chatgpt}/README.md`.
3. Write `build.sh`.
4. Write `tests/build_test.sh` (plain POSIX `sh`, no dependencies) covering build and install behaviour against temp directories — never the real `$HOME`.
5. Run `./build.sh` once and inspect `dist/` against the example folders.

## Files touched

- `build.sh` (new)
- `templates/*/install.sh`, `templates/*/README.md` (new)
- `tests/build_test.sh` (new)
- `dist/` (generated)

## Verification

- `./build.sh` output diffed against the example folders: the rules should differ only by the source changes from `platform-agnostic-rules.plan.md`.
- Tests in `tests/build_test.sh` (run by Luke):
  - Happy path: all four folders built with the expected files and frontmatter; single-platform builds; chatgpt file contains every rule as an `##` section; each installer's `global` and `workspace` modes put files in the right place.
  - Sad path: unknown platform and missing source rule fail without touching `dist/`; stale files are removed on rebuild; installers reject missing modes and non-existent workspace paths; existing differing entry files are backed up, identical ones aren't.
