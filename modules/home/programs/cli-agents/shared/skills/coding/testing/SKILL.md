---
name: testing
description: "Use when writing, changing, or reviewing tests, doing TDD, adding a regression test, or deciding what to test. Covers testing behavior over implementation and avoiding mirror tests, excessive mocking, and happy-path-only coverage."
---

# Testing: Behavior Over Implementation

Good test: observable outcome, catches plausible regression.

## Rules

1. **Expectations from contract:** spec, types, docs, user requirement. Read implementation only for setup, boundaries, failure paths. Never copy incidental behavior into assertions.
2. **Real collaborators first.** Mock only external/nondeterministic boundaries when slow, unreliable, unsafe. Never mock internal call chains.
3. **Test public interface.** Internal unit only when own contract impractical to reach otherwise.
4. **Never delete/weaken failing test to get green.** Update only when contract intentionally changed. State reason.
5. **Distinct cases only.** Each exposes another plausible failure. One test can suffice.
6. **Assert meaningful outcome:** explicit assertion or framework-observed success/failure.

## What to cover

- Name contract, observer, smallest regression worth preventing.
- Lowest layer seeing outcome. Unit: isolated logic. Integration: boundary. E2E: critical user journey only.
- Priority: boundaries, errors, state transitions, equivalence classes, happy path.
- Bug fix: smallest test failing before fix.
- Skip language/framework internals, third-party correctness, trivial getters, setters, constructors, delegation, unless local behavior changes contract.

## Workflow

- Clear contract: write test first, run, confirm clear failure.
- Test after implementation: derive expectation independently.
- Run narrowest relevant test. Stop when contract defended.

## Check

- Remove guard, transition, or comparison: test fails?
- Hardcoded answer passes? Broaden scenario.
- Name states expected behavior? Failure explainable in one sentence?

## References

- [Test selection and coverage](references/test-design.md)
- [Anti-patterns and repairs](references/anti-patterns.md)
- [Techniques](references/techniques.md): TDD caveats, property testing, Rust, Python, TypeScript/JavaScript
- [Worked examples](references/examples.md)
- [Background and sources](references/background.md)
