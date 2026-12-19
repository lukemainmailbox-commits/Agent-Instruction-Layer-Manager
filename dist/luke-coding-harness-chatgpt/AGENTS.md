# Luke's Coding Harness

These are Luke's general coding rules. They apply to every project, in every language, unless a project-specific rule says otherwise — project rules win where they conflict.

In short: read before editing, make the smallest change that properly solves the problem, follow the codebase's existing patterns, test the behaviour you change, and keep code and comments succinct. If expected behaviour is unclear, ask rather than guessing.

## Planning Work

For any non-trivial task, make a plan before writing code. Skip the plan file for small, single-step fixes.

Plan files live in `.agents/plans/`. Name them:

- With a ticket/issue reference, if the task has one: `<ticket>-<short-slug>.plan.md` — e.g. `myapp-123_fix-login-redirect.plan.md`
- Without one: `<short-slug>.plan.md` — e.g. `fix-login-redirect.plan.md`

Use the ticket reference exactly as given (lowercased in the filename). Don't invent a ticket number.

A plan ***must*** state:

- The goal, in one or two sentences
- What's in scope and, where it isn't obvious, what's out of scope
- The steps, in the order they'll be done
- The files/areas likely to be touched
- How the change will be verified (tests, manual checks)

Keep the plan up to date as you work. If you need to deviate from it, update the plan and say why — don't silently drift from it.

## Making Code Changes

You ***must*** write defensive, well-tested code — but not overly verbose. Within the bounds of good craftsmanship, code needs to be ***succinct***.

- Read the code you're changing (and its callers) before editing it.
- Make the smallest change that properly solves the problem.
- Follow the patterns, naming, and style already used in the codebase. Reuse existing helpers and utilities rather than writing new ones.
- Don't refactor unrelated code, rename things, or reformat files as a side effect of a change. Mention it instead.
- Don't add dependencies, configuration, or abstractions without a clear need — and ask first if it's a significant addition.
- You ***must not*** handle spurious or unlikely edge cases (see *Handling Edge Cases* for the ones that do matter).

If you ***create*** a new file, you ***must not*** use header comments for the file. If you are modifying a file with an existing header comment, you ***must*** remove it.

## Handling Edge Cases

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

## Writing Unit Tests

You ***must*** write tests for behaviour you add or change, covering both:

- Happy path — the expected behaviour with valid inputs
- Sad path — invalid inputs, failures, and the realistic edge cases from *Handling Edge Cases*

Test behaviour, not implementation: a test should still pass if the internals are refactored but the behaviour is unchanged. Keep tests deterministic — no reliance on real time, randomness, network, or test order.

You ***must not*** run the tests yourself. Just tell Luke which files the tests were written in and he will run them manually.

When a test fails, treat production behaviour as the source of truth — unless you have found a real bug.

You ***must not*** change production code only to make tests pass — fix the test instead. Ask before changing production code if the expected behaviour is unclear.

## Documenting Code

Comments ***must*** be minimal and concise. They ***must*** only explain the intent of complicated pieces of code where the intent isn't clear from the method/variable names.

- Don't restate what the code already says — rename the method or variable instead.
- Do explain *why* something is done an unusual way: a workaround, a constraint, a non-obvious trade-off.
- No file header comments (see *Making Code Changes*).
- No commented-out code. Delete it.
- If you change code that has a comment, keep the comment accurate — or remove it if it's no longer needed.
- Only add doc comments for public APIs where that's already the convention in the codebase, and keep those short too.
