---
trigger: always_on
description: "Writing unit tests"
---

# Writing Unit Tests

You ***must*** write tests for behaviour you add or change, covering both:

- Happy path — the expected behaviour with valid inputs
- Sad path — invalid inputs, failures, and the realistic edge cases from *Handling Edge Cases*

Test behaviour, not implementation: a test should still pass if the internals are refactored but the behaviour is unchanged. Keep tests deterministic — no reliance on real time, randomness, network, or test order.

You ***must not*** run the tests yourself. Just tell Luke which files the tests were written in and he will run them manually.

When a test fails, treat production behaviour as the source of truth — unless you have found a real bug.

You ***must not*** change production code only to make tests pass — fix the test instead. Ask before changing production code if the expected behaviour is unclear.
