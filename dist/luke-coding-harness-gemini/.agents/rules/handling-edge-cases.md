---
trigger: always_on
description: "Handling edge cases in new or modified logic"
---

# Handling Edge Cases

When ***adding or modifying*** programming logic, identify the edge cases that can plausibly happen and ***implement*** handling for them.

Cases that usually matter:

- Boundary conditions (empty, single item, maximum, off-by-one)
- Invalid, missing, or malformed inputs — especially anything from a user, a network, or disk
- Unexpected but reachable user behaviour (double-taps, cancelling, navigating away mid-flow, retrying)

You ***must not*** build handling for spurious or unlikely cases that can't realistically occur given the callers and data involved. That adds verbosity without adding safety. If you're unsure whether a case is real, flag it rather than building elaborate handling for it.

Where you do handle a case:

- Follow best practices for error handling in that codebase/language — don't silently swallow errors.
- Give the user clear feedback where the failure affects them.
- Keep the handling at the point of failure; don't scatter defensive checks through code that can rely on guarantees already established.
