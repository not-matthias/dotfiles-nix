---
name: review
description: Review a diff, PR, or commit for correctness and maintainability using code-style guidance. Use when asked to "review", "review this PR/diff/commit", or give a focused pass before merging. Reviews are read-only unless fixes are explicitly requested. For comment cleanup use deslop.
---

<!--
Sources:
- https://github.com/can1357/oh-my-pi (packages/coding-agent/src/prompts/agents/reviewer.md, bundled /review command)
- https://nimbalyst.com/blog/bugs-ai-writes-patterns-in-ai-generated-code/
- https://gitautoreview.com/blog/code-review-checklist-ai-generated-code
-->

# Review

- Only what the patch introduces. Read full files around each hunk.
- Skip lock files, generated code, snapshots, build output.
- Load [Code Style](skill://code-style) if needed. Follow its precedence rules.

## Get the diff

- Uncommitted: `git diff` and `git diff --cached`
- Branch: `git diff <base>...HEAD` (merge base, excludes base-only commits)
- Commit: `git show <sha>`
- GitHub PR: `gh pr diff <number>`. Local checkout may not match the PR.

## Large diffs

- Under ~500 changed lines: review alone.
- Above: one parallel reviewer per ~500 lines, max ~8. Past that, suggest splitting the PR.
- Group by locality: same module, or a type with its consumers.
- Give each reviewer: file list, this skill, `code-style`, diff command, output format. Inline the diff only when small (<50k chars, ≤20 files).
- Reviewers are read-only.
- Lead: drop duplicates and anything not confirmed by reading code. Merge into one ranked list.

## Report only findings that are

- Concrete: specific lines, real code path, no speculation.
- Actionable: discrete fix, not "consider improving X".
- Unintentional: not a deliberate design choice.
- Introduced by the patch: not pre-existing.
- Proportionate: no rigor absent elsewhere in the codebase.

## LLM failure modes

- Band-aid: guard, try-catch, or null-check at symptom, not root cause.
- Swallowed errors, silent defaults, fake fallbacks (`unwrap_or_default`, `catch {}`, `|| true`).
- Hallucinated or outdated APIs, flags, options, versions.
- Type escape hatches (`any`, `as`, `@ts-ignore`, `.clone()` to dodge borrowck, needless `unsafe`).
- Speculative abstraction: traits, factories, config for a single use.
- Second convention where the repo already has one.
- Half-done cutover: shims, aliases, re-exports, dead code, stale callers.
- Stubs, `TODO`, placeholders, partial features presented as done.
- Unrelated churn: reformatting, renames, drive-by edits.
- New variant, event, or message not handled at consumer. Consumer is often outside the diff: read it.
- Mirror tests: assert implementation, echo mocks, tautologies.

## Output

Order by priority:

- `P0` blocks merge (data loss, security, broken build) · `P1` fix now · `P2` should fix · `P3` nit
- `[P1] path:line — imperative title` + one line: problem, trigger, fix. Line range ≤10 lines, inside the diff.

End with one-line verdict. Nothing worth flagging: say so. Never manufacture findings.
