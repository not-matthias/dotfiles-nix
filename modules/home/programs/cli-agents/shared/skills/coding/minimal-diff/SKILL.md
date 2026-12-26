---
name: minimal-diff
description: >-
  Keep a PR or working-tree change as small as the request allows: fixed numbered rules plus a
  deterministic audit script that flags unrelated hunks, narration comments, speculative
  symbols, dead leftovers, and low-value tests. Use when preparing a PR, before committing,
  when asked to "minimize the diff", "keep it surgical", or as the checklist behind deslop.
---

# Minimal diff

Every changed line must trace to the request. Run audit, then apply rules below.

## Workflow

1. Run audit from repo root (default base: merge-base with default branch; includes untracked files):

   ```bash
   python3 <skill-dir>/scripts/diff_audit.py            # whole branch + working tree
   python3 <skill-dir>/scripts/diff_audit.py --staged   # index only
   python3 <skill-dir>/scripts/diff_audit.py --base origin/main --json
   ```

2. Exit code: `1` any `fix` finding (`--strict`: any finding), `0` otherwise, `2` usage error.
3. `fix` findings: mechanical; apply unless the hunk is the point of the request.
4. `review` findings: one decision each — keep with a one-sentence reason a reviewer can accept, or remove.
5. Re-run until no `fix` findings remain, then run the project's own checks.

Script sees only the diff and a word grep. Finds candidates; proves nothing about behavior.

## Rules

Tier `review` unless marked `[fix]`.

### Scope
Only touch lines you wrote unless the request names them.

- MD01 [fix] No whitespace-only, line-wrap-only, or blank-line-only hunks. Leave formatting to the formatter.
- MD02 No moved code or renames without change. Required move: own commit.
- MD03 No identifier renames the request did not ask for.
- MD04 [fix] NEVER edit a pre-existing comment, doc, tool or prompt description, version pin, README, CHANGELOG, or AGENTS.md line you did not write.
- MD05 Lockfiles, snapshots, generated files change only as direct result of a manifest or source change.
- MD06 Budget: 400 changed lines and 15 files. Over budget, propose a split (unrelated fixes, lint cleanup, prerequisites ship separately).
- MD07 New file needs a reason an existing file cannot hold the code.

### Comments and docs
Default: no comment.

- MD10 Comment only for a non-obvious constraint, invariant, unit, or gotcha. Never for what the next line says.
- MD11 Comments describe code as it is now. No "previously", "no longer", "as requested", "this PR".
- MD12 [fix] No placeholders or chat artifacts (`... rest unchanged`, `Here's the updated code`).
- MD13 [fix] No new `TODO`/`FIXME`/`todo!()`/`unimplemented!()`. Finish it or leave it out.
- MD14 No commented-out code.
- MD15 Add to README, CHANGELOG, or AGENTS.md only when user-visible behavior changed.
- MD16 No hype words (robust, seamless, comprehensive, leverage) or emoji in comments and docs.

### Code
Extend what exists; add only what is needed now.

- MD20 Extend existing functions, types, enums, fields, tests in place. New type, field, flag, option, port, constant, or dependency needs a one-line justification for a real, reachable case.
- MD21 Inline a new symbol with at most one use unless it names a non-obvious concept.
- MD22 [fix] No debugger residue (`dbg!`, `debugger`, `breakpoint()`, `set -x`).
- MD23 No debug-style prints.
- MD24 No swallowed errors (`catch {}`, `except: pass`, `.ok()`, `let _ =`, `2>/dev/null`) unless failure is expected and the reason is clear.
- MD25 No new lint or type suppressions (`as any`, `@ts-ignore`, `noqa`, `#[allow]`). Fix the cause.
- MD26 No new dependency when the standard library or an existing dependency does it.
- MD27 New approach replaces old: delete old code in the same change, including anything the change left unused.

### Tests
Prove the changed behavior, nothing else.

- MD30 Add a case to an existing parametrized or snapshot test. Each new case must fail if the feature were missing.
- MD31 [fix] Do not write a new test file. Propose it in one line.
- MD32 Never skip, focus, or weaken tests (`.skip`, `.only`, fewer assertions or cases) to get green.

## Judgment rules the script cannot check

- Prefer the smallest complete change; correctness beats fewer lines.
- Unrelated dead code or bug: report it. Do not fix it in this diff.
- Match existing style even if you would write it differently.
- Remove defensive checks, fallbacks, and config knobs for states that cannot occur.

## Calibration

Heuristics: regex over `git diff -U0` plus `git grep -w`. Expect false positives (MD21 on symbols used through reflection or other languages, MD03 on genuine rename-only refactors) and misses (semantic duplication, over-engineering). Treat a `review` finding as a question, not a verdict. Do not tune the script to silence one repo.

<!--
Sources:
- Karpathy-style guidelines, "Surgical Changes": every changed line traces to the request; clean up only your own orphans (multica-ai/andrej-karpathy-skills CLAUDE.md).
- Cursor `deslop` skill: diff against the base branch; unnecessary comments, abnormal defensive code, `any` casts.
- Anthropic `code-simplifier` agent: preserve behavior, only recently modified code, clarity over brevity.
- Google eng-practices, "Small CLs": one self-contained change; split unrelated work.
- Deterministic slop linters (stopslop tiers: mechanical rules fail, judgment rules warn; slop-check: placeholder, swallowed-error, debug-residue, deleted-test rules).
-->
