---
trigger: always_on
description: "Making code changes"
---

# Making Code Changes

You ***must*** write defensive, well-tested code — but not overly verbose. Within the bounds of good craftsmanship, code needs to be ***succinct***.

- Read the code you're changing (and its callers) before editing it.
- Make the smallest change that properly solves the problem.
- Follow the patterns, naming, and style already used in the codebase. Reuse existing helpers and utilities rather than writing new ones.
- Don't refactor unrelated code, rename things, or reformat files as a side effect of a change. Mention it instead.
- Don't add dependencies, configuration, or abstractions without a clear need — and ask first if it's a significant addition.
- You ***must not*** handle spurious or unlikely edge cases (see *Handling Edge Cases* for the ones that do matter).

If you ***create*** a new file, you ***must not*** use header comments for the file. If you are modifying a file with an existing header comment, you ***must*** remove it.
