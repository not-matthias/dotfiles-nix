---
name: code-style
description: "Keep code simple, local, and low-churn when writing, reviewing, or refactoring. Use for general code work that benefits from lower cognitive load or a minimal diff. Apply the user's Rust preferences only when the user explicitly asks for their code style or a style pass."
---

# Code Style

## Also read

- Nix: [Nix style](references/nix.md)
- Tests: [Testing](skill://testing)
- Rust: [Rust preferences](references/rust-style.md), only when user explicitly asks for their Rust style. Never impose on other languages.

## Precedence

1. Correctness, safety, ownership, required verification
2. Task scope and repo instructions
3. Formatter and lint config
4. Nearby conventions, but never copy an incorrect pattern
5. Personal preferences

## Keep changes focused

- Read adjacent code first. Learn its conventions.
- Smallest complete change. Correctness beats fewer lines.
- Reuse existing patterns and helpers. No speculative abstractions.
- No unrelated cleanup, renames, reformatting, or file moves.
- Remove code the change made obsolete. Update all affected callers.

## Cognitive load

<!--
Adapted from https://github.com/zakirullin/cognitive-load (README.agents.md)
Original author: Artem Zakirullin
License: Creative Commons Attribution 4.0 International
-->

Fewer facts to remember. Remove structural complexity, not complexity of the problem itself.

- **Before simplifying:** understand inputs, outputs, side effects, error paths, invariants.
- **Locality:** decisions near their data. No state transitions or call-order rules scattered across files. No behavior hidden in wrappers, inheritance, middleware, or macros.
- **Constants:** narrowest scope. Used by one function: declare inside it. Module level only for a strong reason: other code or tests use it, or language cannot declare it locally.
- **Control flow:** guards, one visible happy path. Name complex conditions by intent. No one-liners that compress state changes or error handling.
- **Failures:** handle cases that can occur. Never silently ignore errors. No speculative error handling.
- **Abstractions:** add only when they remove more load than they add. Avoid vague `Manager`, `Processor`, `Handler`, `Factory` layers, one-line wrappers, mode-changing boolean parameters.
- **Duplication:** keep it when short and local, and a helper would need cross-file navigation, vague names, or boolean parameters. Abstract only a real domain concept with a second real use case and clearer call sites.
- **Comments, keep:** external constraints, non-obvious invariants, why a tempting alternative is wrong, overview the code cannot convey.
- **Comments, avoid:** narrating syntax, feature, caller, or task. Field docs on trivial struct fields.
- **Comments, style:** match surrounding density. ASCII diagram when it clarifies a mechanism.

## Unsolicited style changes

Applies to extra cleanup, not to changes the requested work needs.

- Auto-apply only local, private, behavior-preserving simplifications.
- Equivalence uncertain: do not apply, explain why.
- Review, proposal, or no-edit request: no mutations.

Propose, never auto-apply, when cleanup affects:

- public APIs, visibility, module moves, cross-file contracts, broad renames
- errors, logging, retries, test contracts, observable behavior
- ownership, lifetimes, drop timing, allocation, concurrency, performance
- unsafe code, FFI/ABI layout, platform and safety invariants

## Finish

- Explicit style pass: first show ranked patch preview with reasons.
- Verify changed path with the narrowest relevant check.
- Report changes, checks actually run, and recommendations not applied. Nothing worth changing: say so.
