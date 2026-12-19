# Bundle arbitrary root Markdown files into a single global agent file per platform

## Goal

Update `build.sh` to auto-discover one or more non-empty `*.md` files in the project root (excluding `README.md`) and bundle them into a single global agent file (`CLAUDE.md` for Claude; `AGENTS.md` for Cursor, Gemini, and ChatGPT) per platform, following the existing `dist/luke-coding-harness-<platform>/` build layout.

## Scope

In scope:

- `build.sh` — replace the hardcoded rule list, metadata, frontmatter, and index generation with root `*.md` discovery and direct concatenation separated by `\n---\n\n`.
- `templates/{cursor,claude,gemini}/install.sh` — install only the single entry file (`AGENTS.md` or `CLAUDE.md`) without modular rules folders.
- `templates/{cursor,claude,gemini,chatgpt}/README.md` — document the single bundled agent file layout and build behaviour.
- `tests/build_test.sh` — update existing tests and add happy/sad-path coverage for arbitrary filenames, single/multiple files, `README.md` exclusion, missing trailing newlines, empty/non-md entries, and missing source errors.
- `dist/` — regenerated output from running `./build.sh`.

Out of scope:

- Any changes to the existing root `*.md` rule files.
- `templates/chatgpt/install.sh` (already single-file `AGENTS.md`).

## Steps

1. Write this plan file in `.agents/plans/flexible-root-files.plan.md`.
2. Update `build.sh` to validate platforms and require at least one non-empty non-`README.md` root markdown file before modifying `dist/`, then concatenate discovered files in glob order separated by `\n---\n\n` using `awk '1' < "$f"` to ensure trailing newlines.
3. Update `templates/claude/install.sh`, `templates/gemini/install.sh`, and `templates/cursor/install.sh` to copy only the single entry file (keeping `copy_entry()` backups and validation).
4. Update all four `templates/*/README.md` files to reflect the single-file bundle output.
5. Update `tests/build_test.sh` to test the new bundling and single-file install behaviour.
6. Run `sh -n` on all shell scripts and run `./build.sh` to inspect the generated `dist/` output. Leave running `tests/build_test.sh` to Luke.

## Files touched

- `.agents/plans/flexible-root-files.plan.md` (new)
- `build.sh`
- `templates/cursor/install.sh`, `templates/claude/install.sh`, `templates/gemini/install.sh`
- `templates/cursor/README.md`, `templates/claude/README.md`, `templates/gemini/README.md`, `templates/chatgpt/README.md`
- `tests/build_test.sh`
- `dist/` (regenerated, gitignored)

## Verification

- `sh -n` exits 0 with no output on `build.sh`, `templates/*/install.sh`, and `tests/build_test.sh`.
- `./build.sh` builds all four `dist/luke-coding-harness-<platform>/` folders containing only `README.md`, `install.sh`, and `AGENTS.md`/`CLAUDE.md` (no `.cursor`, `.claude`, or `.agents` directories), with all root `.md` files concatenated in alphabetical order separated by `---` and original headings preserved.
- Unit tests in `tests/build_test.sh` (run manually by Luke).
