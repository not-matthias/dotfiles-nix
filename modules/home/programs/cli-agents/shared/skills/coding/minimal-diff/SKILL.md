---
name: minimal-diff
description: >-
  Keep a PR or working-tree change as small as the request allows: fixed numbered rules plus a
  deterministic audit script that flags unrelated hunks, narration comments, speculative
  symbols, dead leftovers, and low-value tests. Use when preparing a PR, before committing,
  when asked to "minimize the diff", "keep it surgical", or as the checklist behind deslop.
---

# Minimal diff

Every changed line must trace to the request. Run the audit, then apply the rules below.

## Workflow

1. Run the audit from the repo root (default base: merge-base with the default branch; includes untracked files):

   ```bash
   python3 <skill-dir>/scripts/diff_audit.py            # whole branch + working tree
   python3 <skill-dir>/scripts/diff_audit.py --staged   # index only
   python3 <skill-dir>/scripts/diff_audit.py --base origin/main --json
   ```

2. Exit code: `1` when any `fix` finding exists (`--strict`: any finding), `0` otherwise, `2` on usage error.
3. `fix` findings are mechanical: apply them unless the hunk is the point of the request.
4. `review` findings need one decision each: keep with a one-line reason, or remove.
5. Re-run until no `fix` findings remain, then run the project's own checks.

The script only sees the diff and a word grep. It proves nothing about behavior; it finds candidates.

## Rules

Scope. Only touch lines you wrote unless the request names them.

| ID | Rule | Tier |
|----|------|------|
| MD01 | No whitespace-only, line-wrap-only, or blank-line-only hunks. Leave formatting to the formatter. | fix |
| MD02 | No moved code or renames without change. If a move is required, do it in its own commit. | review |
| MD03 | No identifier renames the request did not ask for. | review |
| MD04 | NEVER edit a pre-existing comment, doc, tool or prompt description, version pin, README, CHANGELOG, or AGENTS.md line you did not write. | fix |
| MD05 | Lockfiles, snapshots and generated files change only as the direct result of a manifest or source change. | review |
| MD06 | Budget: 400 changed lines and 15 files. Over budget, propose a split (unrelated fixes, lint cleanup, and prerequisites ship separately). | review |
| MD07 | New files need a reason an existing file cannot hold the code. | review |

Comments and docs. Default is no comment.

| ID | Rule | Tier |
|----|------|------|
| MD10 | Add a comment only for a non-obvious constraint, invariant, unit, or gotcha. Never for what the next line says. | review |
| MD11 | Comments describe the code as it is now. No "previously", "no longer", "as requested", "this PR". | review |
| MD12 | No placeholders or chat artifacts (`... rest unchanged`, `Here's the updated code`). | fix |
| MD13 | No new `TODO`/`FIXME`/`todo!()`/`unimplemented!()`. Finish it or leave it out. | fix |
| MD14 | No commented-out code. Git keeps history. | review |
| MD15 | Add to README, CHANGELOG or AGENTS.md only when user-visible behavior changed. | review |
| MD16 | No hype words (robust, seamless, comprehensive, leverage) or emoji in comments and docs. | review |

Code. Extend what exists; add what is needed now.

| ID | Rule | Tier |
|----|------|------|
| MD20 | Extend existing functions, types, enums, fields and tests in place. A new type, field, flag, option, port, constant or dependency needs a one-line justification for a real, reachable case. | review |
| MD21 | A new symbol with at most one use is inlined unless it names a non-obvious concept. | review |
| MD22 | No debugger residue (`dbg!`, `debugger`, `breakpoint()`, `set -x`). | fix |
| MD23 | No debug-style prints. | review |
| MD24 | No swallowed errors (`catch {}`, `except: pass`, `.ok()`, `let _ =`, `2>/dev/null`) unless the failure is expected and the reason is clear. | review |
| MD25 | No new lint or type suppressions (`as any`, `@ts-ignore`, `noqa`, `#[allow]`). Fix the cause. | review |
| MD26 | No new dependency when the standard library or an existing dependency does it. | review |
| MD27 | When a new approach replaces an old one, delete the old code in the same change, including anything the change left unused. | review |

Tests. Prove the changed behavior, nothing else.

| ID | Rule | Tier |
|----|------|------|
| MD30 | Add a case to an existing parametrized or snapshot test. Each new case must fail if the feature were missing. | review |
| MD31 | Do not write a new test file. Propose it in one line. | fix |
| MD32 | Never skip, focus, or weaken tests (`.skip`, `.only`, fewer assertions or cases) to get green. | review |

## Judgment rules the script cannot check

- Prefer the smallest complete change; correctness beats fewer lines.
- If you notice unrelated dead code or a bug, report it. Do not fix it in this diff.
- Match existing style even if you would write it differently.
- Defensive checks, fallbacks and config knobs for states that cannot occur are slop: remove them.
- A `review` finding you keep needs a one-sentence reason a reviewer can accept.

## Calibration

Heuristics are regex over `git diff -U0` plus `git grep -w`. Expect false positives (MD21 on symbols used through reflection or other languages, MD03 on genuine rename-only refactors) and misses (semantic duplication, over-engineering). Treat a `review` finding as a question, not a verdict. Do not tune the script to silence one repo.

## Sources

- Karpathy-style guidelines, "Surgical Changes": every changed line traces to the request; clean up only your own orphans (multica-ai/andrej-karpathy-skills CLAUDE.md).
- Cursor `deslop` skill: diff against the base branch; unnecessary comments, abnormal defensive code, `any` casts.
- Anthropic `code-simplifier` agent: preserve behavior, only recently modified code, clarity over brevity.
- Google eng-practices, "Small CLs": one self-contained change; split unrelated work.
- Deterministic slop linters (stopslop tiers: mechanical rules fail, judgment rules warn; slop-check: placeholder, swallowed-error, debug-residue, deleted-test rules).
