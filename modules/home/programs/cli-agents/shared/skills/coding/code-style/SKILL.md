---
name: code-style
description: "Keep code simple, local, and low-churn when writing, reviewing, or refactoring. Use for general code work that benefits from lower cognitive load or a minimal diff. Apply the user's Rust preferences only when the user explicitly asks for their code style or a style pass."
---

# Code Style

## Read the applicable guidance

- Only when explicitly asked to apply or review the user's Rust style, also read [Rust preferences](references/rust-style.md). Do not impose them on other languages.
- For Nix, also read [Nix style](references/nix.md).
- When writing or reviewing tests, use [Testing](skill://testing).

## Scope and precedence

Correctness, safety, ownership, and required verification constrain every change. Within those constraints, follow the user's task scope and repository instructions, formatter/lint configuration, and nearby conventions before personal preferences. Do not copy an incorrect pattern merely for consistency.

Inspect the named or changed code and enough adjacent code to understand its conventions. Keep changes within the requested scope and leave formatting to the project formatter.

## Keep changes focused

- Make the smallest complete change that solves the requested problem.
  Correctness matters more than minimizing changed lines.
- Reuse existing patterns and helpers; avoid speculative abstractions.
- Avoid unrelated cleanup, renaming, reformatting, and file moves.
- Remove code made obsolete by the change and update all affected callers.

## Cognitive load

<!--
Adapted from https://github.com/zakirullin/cognitive-load (README.agents.md)
Original author: Artem Zakirullin
License: Creative Commons Attribution 4.0 International
-->

Reduce the facts a maintainer must remember to understand the code. Remove complexity introduced by structure, not complexity inherent in the problem. Understand inputs, outputs, side effects, error paths, and invariants before simplifying.

- **Locality:** Keep decisions near the data they depend on. Do not scatter state transitions and call-order requirements across files or hide behavior behind wrappers, inheritance, middleware, or macros.
- **Constants:** Declare a constant in the narrowest scope that uses it; one used by a single function belongs inside that function. Keep it at module level only for a strong reason, e.g. other code or tests use it, or the language cannot declare it locally.
- **Control flow:** Prefer guards and one visible happy path. Name complex conditions by their intent. Prefer explicit, debuggable code over one-liners that compress state changes or error handling.
- **Failures:** Handle cases that can occur; do not silently ignore errors or invent speculative error handling.
- **Abstractions:** Add a helper, class, trait, interface, or module only when it removes more cognitive load than it adds. Avoid vague `Manager`, `Processor`, `Handler`, or `Factory` layers, one-line wrappers, and boolean parameters that change a function's mode.
- **Duplication:** Keep short, local duplication when the shared concept is not stable or a helper would require cross-file navigation, vague names, or boolean parameters. Abstract when the repeated behavior is a real domain concept and call sites become easier to read, not before a second real use case is understood.
- **Comments:** Keep comments about external constraints, non-obvious invariants, why a tempting alternative is wrong, or an overview the local code cannot convey. Do not narrate syntax or the feature, caller, or task that prompted a change. Match the surrounding comment density. Use an ASCII diagram when it clarifies a mechanism. Add struct field doc comments only on complex types, not trivial fields.

## Unsolicited style changes

These boundaries govern additional style cleanup, not changes needed to implement an explicitly requested feature, fix, or migration.

Auto-apply only local, private, behavior-preserving simplifications. Propose rather than apply additional cleanup that affects:

- public APIs, visibility, module moves, cross-file contracts, or broad renames;
- errors, logging, retries, test contracts, or observable behavior;
- ownership, lifetimes, drop timing, allocation, concurrency, or performance;
- unsafe code, FFI/ABI layout, or platform and safety invariants.

If equivalence is uncertain, leave the cleanup unapplied and explain why. A request for review, proposals, or no edits does not authorize mutations.

## Workflow

1. Establish the local convention and affected behavior.
2. Apply the relevant guidance within the task's authorization. For an explicit style pass, first show a concise ranked patch preview with the reason for each change.
3. Exercise the changed path using the narrowest relevant verification.
4. Report meaningful changes, checks actually run, and recommendations left unapplied. If no material change is warranted, say so.
