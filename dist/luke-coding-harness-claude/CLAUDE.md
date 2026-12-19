# Luke's Coding Harness

These are Luke's general coding rules. They apply to every project, in every language, unless a project-specific rule says otherwise — project rules win where they conflict.

The detailed rules live in `.claude/rules/` and load at the start of every session:

- `planning-work.md` — plan non-trivial work first; how to name and write plan files
- `making-code-changes.md` — defensive but succinct code, smallest proper change, no file header comments
- `handling-edge-cases.md` — handle realistic edge cases; never build for spurious ones
- `writing-unit-tests.md` — happy + sad path tests; Luke runs tests himself, so never run them, just say which files they're in
- `documenting-code.md` — minimal comments that explain intent/why, never what the code already says

In short: read before editing, make the smallest change that properly solves the problem, follow the codebase's existing patterns, test the behaviour you change, and keep code and comments succinct. If expected behaviour is unclear, ask rather than guessing.
