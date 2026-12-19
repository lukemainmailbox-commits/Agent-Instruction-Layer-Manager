---
trigger: always_on
description: "Documenting code"
---

# Documenting Code

Comments ***must*** be minimal and concise. They ***must*** only explain the intent of complicated pieces of code where the intent isn't clear from the method/variable names.

- Don't restate what the code already says — rename the method or variable instead.
- Do explain *why* something is done an unusual way: a workaround, a constraint, a non-obvious trade-off.
- No file header comments (see *Making Code Changes*).
- No commented-out code. Delete it.
- If you change code that has a comment, keep the comment accurate — or remove it if it's no longer needed.
- Only add doc comments for public APIs where that's already the convention in the codebase, and keep those short too.
