---
name: deslop
description: "Use when asked to \"deslop\", \"remove AI slop\", \"simplify\", or clean up changes before a PR. Removes narrating comments and docs, redundant or dead code, and over-engineering from the current task's changes, and flags low-value tests. To only shrink the diff, use minimal-diff."
---

# Deslop

Remove redundant prose and code. Never change behavior.

## Scope

- Changes from this task only, including its commits. Judge ownership by request, conversation, diff. Dirty/staged content not automatically yours.
- Load [Code Style](../code-style/SKILL.md) for simplification rules, mutation boundaries.
- Run [Minimal diff](../minimal-diff/SKILL.md) audit script first. Findings: candidates, not verdicts.
- Apply local, high-confidence, behavior-preserving fixes. Review-only request: apply nothing.
- Uncertain: leave unapplied, explain.
- No refactor of surrounding code. No new comments, docstrings, type annotations.

## PR scope

- Review full PR diff against current target branch, not latest commit only.
- After base rewrite, separate stale ancestry from intentional changes. Never rewrite history without authorization.
- Propose splitting unrelated fixes and lint cleanup, even when correct. Keep prerequisites only with explicit dependency on requested behavior.
- Before parallel CLI or config model: compare related implementation (active worktrees, pinned dependencies): syntax, defaults, validation, forwarding.
- Propose contract changes separately from cleanup.

## Comments and docs

Judge each sentence separately.

Remove:

- restated code, task/PR narration
- absent or removed features
- private dev artifacts; anything needing diff or earlier version
- rationale only explaining why a bug fix works
- request provenance: customers, repositories, incidents, reproduction stories. True/public does not make relevant.

Keep:

- non-obvious reasons, invariants, external constraints, gotchas, units, edge cases
- names defining affected scope or compatibility
- history only when affecting use of code; durable ticket, PR, permalink
- clear prose. Never compress only to shorten.

Unsure: leave unchanged, flag.

Examples:

- Remove: "Repository X reads this register at import time." Names triggering caller, not general behavior.
- Keep: "Linux emulates these register reads, so they succeed natively." Platform constraint.
- Flag: "Library X requires this fallback." Compatibility constraint, or only reproducer?

## Code

- Look for simpler approach, duplicate logic, unused imports/variables, dead branches, commented-out code.
- Remove speculative wrappers, config, error handling, future-proofing only when adding no useful behavior. Keep abstractions helping organization/maintainability.
- Flag mode-specific fields passed through many layers. Prefer payload-bearing variants removing invalid combinations and plumbing.
- No second parser enum when CLI can parse complete value directly.

## Tests

- Tests changed: load [Testing](skill://testing).
- Each added test: changed behavior + plausible consumer-visible regression.
- Propose separating coverage of unchanged internals unless new caller creates distinct risk.
- Remove framework-only assertions, mirror tests, redundant cases.
- No production abstractions or opaque test machinery only to shorten setup.
- Flag meaningful coverage before removal. State loss. One-off smoke evidence is not regression coverage.

## Finish

- Review every added/modified prose block separately from code, including changelog, release notes.
- Cross-component CLI change: run actual caller with pinned callee, including argument boundaries. Parsing one component alone proves nothing about compatibility.
- After cleanup edits: run relevant existing checks. Fix failures cleanup caused. Report unresolved.
- List meaningful cuts and checks run. Nothing to change: say so. Never manufacture findings.
