---
trigger: always_on
description: "Planning work and naming plan files"
---

# Planning Work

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
