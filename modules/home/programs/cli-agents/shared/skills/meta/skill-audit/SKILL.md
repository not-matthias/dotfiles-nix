---
name: skill-audit
description: "Use when asked to trim, shorten, compress, or rewrite a SKILL.md or AGENTS.md in dotfiles-nix, or to rank skills by usage or size and find unused ones. Covers omp spot, omp compress, and skill-usage.csv. To merge or retire skills, use consolidate-skills."
---

# Skill audit

Audit, trim, compress first-party skills; lose no rules.

## Paths

- Skills: `modules/home/programs/cli-agents/shared/skills/<category>/<name>/SKILL.md`
- Program skills: `shared/program-skills/<name>/`, `ida-pro/skills/`, `idasql/skill/`, `oh-my-pi/skills/`
- Flat farm: `skills.nix` auto-discovers every dir with `SKILL.md`. Delete dir = remove skill.
- **Vendored: never hand-trim.** Skip `third-party/`, `worktrunk/`, `ida-pro/skills/`, any dir with `NOTICE.md` or `LICENSE`. `Source:` comment alone means adapted, not vendored: edit it, keep the credit.
- Repo `AGENTS.md`: symlink to `CLAUDE.md`; edit `CLAUDE.md`.
- Global `~/.omp/agent/skills`, `AGENTS.md`: Nix store symlinks. Edit source here.
- Live copies change only after `bf` (`sudo nixos-rebuild switch --flake .#framework`).

## Script

Run from anywhere in dotfiles-nix. Covers first-party skills only, skips vendored.

```bash
A=<skill-dir>/scripts/audit.py
uv run --script $A usage [--days 30] [--managed]  # reads, sessions, sizes; --managed: ~/.omp managed skills
uv run --script $A check [skill ...]              # frontmatter, code fences, links, scripts never mentioned
uv run --script $A diff [ref] [skill ...]         # vs HEAD: bytes saved, lost comments, URLs, commands
```

- `check`: exit 1 on any finding.
- `diff`: exit 1 on lost source comment or URL. Lost literal: review, restore or report.
- `diff` cannot see lost prose rules. Compare those by reading.

## Usage census

Source: `~/.omp/skill-usage.csv` (columns `timestamp,skill,path,session,cwd`).

- NEVER count `skill://<name>` in session logs: undercounts badly.
- `path`: file read (`references/x` counts under skill). Reference read on most loads belongs merged into `SKILL.md`.
- Startup cost: sum of names + descriptions (one list every session). Body/reference bytes load on use only. Compare sizes separately.
- 0 reads can mean new skill. Check created date or file mtime before calling unused.

## omp spot

```bash
omp spot FILE --json                 # default importance ranking
omp spot FILE --query "GOAL" --json  # rank by one question
```

- Scores 0-1 per line, `null` blanks, relative within one file. Never compare across files.
- Fixed `--name` across compared runs.
- One call per query, `&` + `wait`; ~0.4 s each.
- Tabulate (`awk` numbering + `paste`), read with `:raw`:

```bash
jq -r '.scores[]|if .==null then "-" else (.*100|round|tostring) end' in.json | paste -d'|' - FILE
```

Query quality (six skills, 2026-12-26):

- "specific rule a model would not follow" vs "generic advice": near-duplicates (rank r 0.82). "Generic" scored "do not weaken a failing test" 100. Do not cut from that column.
- "repeats something elsewhere" vs "prevents costly mistake": separates better. Still weak.
- **Cuts come from reading file.** Spot ranks attention only.
- Score = importance, not correctness. Check versions, host lists, paths, line numbers, tool names against repo.

Also check:

- Load trigger: TTSR rules in `cli-agents/oh-my-pi/rules/`; extensions e.g. `extensions/deslop.ts` (session stop after file writes). Fixing trigger beats trimming text.
- Claude Code only syntax: `` !`git status` `` context lines do nothing under omp.

## Rewriting

Target: bullets, short lines, caveman voice. Keep every rule, flag, number, unit, path, exact error, MUST/NEVER. Never invent abbreviations. No arrows in bullets: `:` or sentence.

### omp compress

```bash
omp compress FILE -o OUT.md   # isolated agent session, reports dropped claims
```

- Try first on first-party skills: `omp compress a.md b.md -i -n 8` (or per file with `-o`).
- Applies `semantic-compression` skill: re-encode prose, not word deletion. Its built-in density gate keeps the original under ~10% saving.
- Our threshold for first-party skills: 5% of file bytes. Overrides the ~10% in vendored `semantic-compression`. Under 5%: keep original.
- NEVER let it touch frontmatter `description`. Verify byte-identical after. Rework by hand, see [Descriptions](#descriptions).
- Read every reported loss. Restore source/licence comments draft dropped.
- Code blocks: compare before/after. Compress may turn tables into bullets or drop interactive transcripts. Verify every exact command/flag still present.

### Hand rewrite (already dense or bulleted)

- One idea per line. Label + colon + facts: `- Failures: handle cases that can occur`.
- Shared qualifiers up one level, not repeated per bullet.
- Merge repeated rules into one line where each needed.
- Prefer keep list / remove list / check list over prose paragraphs.
- Drop generic advice strong model already follows when no rule lost. **Report every dropped rule, including merges of reference files.**
- Delete separate reference file only after moving needed content; fix inbound links.

### Descriptions

Description decides when skill loads. Goal: better matching, not fewer bytes.

- Start with "Use when ..." or "Use before ...". Say when to load, not how skill works.
- Keep quoted user phrases ("save note", "spec this out"). Redundant wording helps matching.
- Add what users type or paste: tool names, error strings (`perf_event_paranoid`), example IDs (COD-1234).
- Cut workflow steps, output format, adjectives.
- Overlapping skills: name the other one, e.g. "To merge or retire skills, use consolidate-skills."
- Name only what the body covers. Check after body trims.
- Too vague: loads too often or never. Compare reads in usage census before and after.
- Already clear: leave alone. Longer is fine when it adds a real trigger.
- YAML: double-quote the value, escape inner `"`. Change only `description`.

```yaml
# Before: describes the skill
description: "Creating and debugging Nix packages in dotfiles: fetchers, hashes, overlays."
# After: describes when to load it
description: "Use when adding, updating, or debugging a Nix package in dotfiles-nix: fetchers, hash mismatches, overlays, missing libraries or RPATH errors."
```

## Verify after editing

Run from repo root (omp `cd -` can land elsewhere):

```bash
S=modules/home/programs/cli-agents/shared
out=$(nix-build --no-out-link -E "with import <nixpkgs> {}; callPackage ./$S/skills.nix {}")
A=$S/skills/meta/skill-audit/scripts/audit.py
uv run --script $A check
uv run --script $A diff
git diff --check -- $S
rg -n '<deleted-file>' $S modules/home/programs/cli-agents/oh-my-pi   # dangling references
uv run --script modules/home/programs/cli-agents/oh-my-pi/rules/<rule>.test.py   # if a rule changed
```

- Quote descriptions containing `: `.
- Keep copyright/licence comments (`Source:`, `Adapted from`, CC BY, MIT).
- `gh code-search` does not exist: GitHub code search is `gh search code`. Verify any command you touch.

## Report

- Table per skill: before/after bytes, main change.
- List dropped rules with no replacement.
- Name checks run and results.
- Changes stay uncommitted unless user asks.
- Listed N findings: "do it" means all N.
