---
name: testing
description: |
  How to write meaningful tests that verify behavior, not implementation details.
  Use when writing tests, reviewing test quality, doing TDD, or when the user asks
  for tests. Prevents common AI testing anti-patterns: mirror tests, excessive
  mocking, happy-path-only coverage, and implementation coupling.
---

# Testing: Behavior Over Implementation

Good test: observable outcome, catches a plausible regression.

## Rules

1. **Expectations come from the contract:** spec, types, docs, user requirement. Read the implementation only for setup, boundaries, and failure paths. Never copy incidental behavior into assertions.
2. **Real collaborators first.** Mock only external or nondeterministic boundaries that are slow, unreliable, or unsafe. Never mock internal call chains.
3. **Test the public interface.** Internal unit only when it has its own contract that is impractical to reach otherwise.
4. **Never delete or weaken a failing test just to get green.** Update only when the contract intentionally changed. State the reason.
5. **Only distinct cases.** Each must expose another plausible failure. One test can be enough.
6. **Assert a meaningful outcome:** explicit assertion or framework-observed success or failure.

## What to cover

- Name the contract, who observes it, and the smallest regression worth preventing.
- Lowest layer that sees the outcome. Unit: isolated logic. Integration: boundary. E2E: critical user journey only.
- Priority: boundaries, errors, state transitions, equivalence classes, happy path.
- Bug fix: smallest test that would have failed before the fix.
- Skip language or framework internals, third-party correctness, trivial getters, setters, constructors, and delegation, unless local behavior changes the contract.

## Workflow

- Clear contract: write test first, run it, confirm a clear failure.
- Test after implementation: still derive the expectation independently.
- Run the narrowest relevant test. Stop when the contract is defended.

## Check

- Remove the guard, transition, or comparison: does the test fail?
- Hardcoded answer passes? Broaden the scenario.
- Name states expected behavior? Failure explainable in one sentence?

## References

- [Test selection and coverage](references/test-design.md)
- [Anti-patterns and repairs](references/anti-patterns.md)
- [Techniques](references/techniques.md): TDD caveats, property testing, Rust, Python, TypeScript/JavaScript
- [Worked examples](references/examples.md)
- [Background and sources](references/background.md)
