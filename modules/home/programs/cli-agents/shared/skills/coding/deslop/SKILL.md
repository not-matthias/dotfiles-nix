---
name: deslop
description: >-
  Remove AI-generated slop from the comments and docs a change introduces (task/PR
  narration, comments restating the code, references to things the reader cannot
  see), flag low-value tests it adds, and review changed code for redundancy, dead
  code, and over-engineering. Only touches changes attributable to the task. Use when the user
  asks to "deslop", "remove AI slop", "simplify", or clean up before a PR.
---

# Deslop

Remove redundant prose and code. Never change behavior.

## Scope

- Only changes from this task, including its commits. Judge ownership by request, conversation, and diff. Dirty or staged content is not automatically yours.
- Load [Code Style](../code-style/SKILL.md) for simplification rules and mutation boundaries.
- Run the [Minimal diff](../minimal-diff/SKILL.md) audit script first. Findings are candidates, not verdicts.
- Apply local, high-confidence, behavior-preserving fixes. Review-only request: apply nothing.
- Uncertain: leave unapplied, explain.
- Do not refactor surrounding code. Do not add comments, docstrings, or type annotations.

## PR scope

- Review full PR diff against current target branch, not only latest commit.
- After a base rewrite, separate stale ancestry from intentional changes. Never rewrite history without authorization.
- Propose splitting out unrelated fixes and lint cleanup, even when correct. Keep prerequisites only when the dependency is explicit.
- Before adding a parallel CLI or config model, compare the related implementation, including active worktrees and pinned dependencies: syntax, defaults, validation, forwarding.
- Propose contract changes separately from cleanup.

## Comments and docs

Judge each sentence separately.

Remove:

- restated code, task/PR narration
- absent or removed features
- private development artifacts, anything that needs a diff or earlier version to understand
- rationale that only explains why a bug fix works
- request provenance: customers, repositories, incidents, reproduction stories. True or public does not mean relevant.

Keep:

- non-obvious reasons, invariants, external constraints, gotchas, units, edge cases
- names that define affected scope or compatibility
- history only when it affects how to use the code, with a durable ticket, PR, or permalink
- clear prose. Never compress only to shorten.

Unsure: leave unchanged, flag it.

Examples:

- Remove: "Repository X reads this register at import time." Names the triggering caller, not general behavior.
- Keep: "Linux emulates these register reads, so they succeed natively." Platform constraint.
- Flag: "Library X requires this fallback." Compatibility constraint, or only the reproducer?

## Code

- Look for simpler approach, duplicate logic, unused imports or variables, dead branches, commented-out code.
- Remove speculative wrappers, config, error handling, and future-proofing only when they add no useful behavior. Keep abstractions that help organization or maintainability.
- Flag mode-specific fields passed separately through many layers. Prefer payload-bearing variants when they remove invalid combinations and plumbing.
- No second parser enum when the CLI can parse the complete value directly.

## Tests

- Tests changed: load [Testing](skill://testing).
- Each added test needs a changed behavior and a plausible consumer-visible regression.
- Propose separating coverage of unchanged internals, unless the new caller creates a distinct risk.
- Remove framework-only assertions, mirror tests, redundant cases.
- No production abstractions or opaque test machinery just to shorten setup.
- Flag meaningful coverage before removing it. State what is lost. One-off smoke evidence is not regression coverage.

## Finish

- Review every added or modified prose block separately from code, including changelog and release notes.
- Cross-component CLI change: run the actual caller with its pinned callee, including argument boundaries. Parsing one component alone proves nothing about compatibility.
- After cleanup edits, run relevant existing checks. Fix failures the cleanup caused. Report unresolved ones.
- List meaningful cuts and checks actually run. Nothing to change: say so. Never manufacture findings.
