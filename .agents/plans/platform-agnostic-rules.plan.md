# Make the source rules platform-agnostic

## Goal

Rewrite the five source rule files at the project root so they're plain Markdown with no Cursor-specific syntax, paths, or conventions — usable as-is in Antigravity, Claude, Cursor, ChatGPT, or any other assistant, and suitable as the single source the platform bundles are built from.

## Scope

In scope — the five source files at the project root:

- `planning-work.mdc`
- `making-code-changes.mdc`
- `handling-edge-cases.mdc`
- `writing-unit-tests.mdc`
- `documenting-code.mdc`

Out of scope:

- The platform bundles (`luke-coding-harness-{antigravity,claude,cursor}/`) and their `.zip` files. They already carry platform-specific frontmatter and paths, which is correct for them. Their README "Source" sections will reference the old `.mdc` names; rebuilding the bundles from the new sources is a separate task.
- Any change to the substance of the rules themselves.

## Cursor-specific items found

| Item | Where | Change |
| --- | --- | --- |
| `.mdc` file extension | all five files | Rename to `.md` |
| `alwaysApply: true` / `description` frontmatter | all five files | Remove. Frontmatter is platform-specific (Antigravity needs `trigger`, Cursor needs `alwaysApply`, Claude needs none or `paths`, ChatGPT has no concept of it) and is added per platform when bundling. The H1 heading already describes each rule. |
| `.cursor/plans/` | `planning-work` | `.agents/plans/` — the cross-tool `.agents/` convention, matching the Antigravity bundle and Luke's global rules |
| `_<hash>` plan-filename suffix | `planning-work` | Remove — it mirrors Cursor's auto-generated plan names; other tools don't produce one |
| Cross-references by filename (`see making-code-changes.mdc`) | `documenting-code`, `making-code-changes`, `writing-unit-tests` | Reference the rule by its heading instead (e.g. "see *Handling Edge Cases*"), so it reads correctly whether the rules are separate files or pasted together into one prompt (e.g. ChatGPT custom instructions) |

Platform frontmatter, for reference when the bundles are rebuilt:

| Platform | Location | Frontmatter |
| --- | --- | --- |
| Antigravity | `.agents/rules/*.md` | `trigger: always_on` + `description` |
| Claude Code | `.claude/rules/*.md` | none (always loaded) |
| Cursor | `.cursor/rules/*.mdc` | `alwaysApply: true` + `description` |
| ChatGPT | Custom instructions / project instructions | none — paste bodies |

## Steps

1. Rename each `*.mdc` source file to `*.md`.
2. Strip the YAML frontmatter from each file.
3. In `planning-work.md`, change `.cursor/plans/` → `.agents/plans/` and drop `_<hash>` from the naming patterns and examples.
4. Replace the `.mdc` filename cross-references with references to the rule heading.
5. Verify (below).

## Files touched

- `planning-work.mdc` → `planning-work.md`
- `making-code-changes.mdc` → `making-code-changes.md`
- `handling-edge-cases.mdc` → `handling-edge-cases.md`
- `writing-unit-tests.mdc` → `writing-unit-tests.md`
- `documenting-code.mdc` → `documenting-code.md`

## Verification

- `grep -rniE 'cursor|\.mdc|alwaysApply|hash' *.md` at the project root returns nothing.
- No source file starts with `---` frontmatter.
- Diff each new file against its Cursor-bundle counterpart: the only differences should be the items in the table above.
- Manual read-through: each file stands alone, and all five read correctly concatenated into a single prompt.
