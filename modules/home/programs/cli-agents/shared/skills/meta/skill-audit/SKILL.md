---
name: skill-audit
description: "Audit, trim, rewrite, or compress agent skills in dotfiles-nix: omp spot line ranking, usage census from skill-usage.csv, bullet and caveman rewrites, omp compress, provenance credits, and verification. Use when asked to trim, simplify, shorten, find unused, or rank skills, or to check a SKILL.md or AGENTS.md."
---

# Skill audit

Audit, trim, and compress first-party skills without losing rules.

## Paths

- Skills: `modules/home/programs/cli-agents/shared/skills/<category>/<name>/SKILL.md`
- Program skills: `shared/program-skills/<name>/`, `ida-pro/skills/`, `idasql/skill/`, `oh-my-pi/skills/`
- Flat farm: `skills.nix` auto-discovers every dir with `SKILL.md`. Delete dir = remove skill.
- **Vendored: never hand-trim.** Skip `third-party/`, `worktrunk/`, `ida-pro/skills/` (all carry source credits or `NOTICE.md`/`LICENSE`), and any dir with a `Source:` comment.
- Repo `AGENTS.md` is a symlink to `CLAUDE.md`: edit `CLAUDE.md`.
- Global `~/.omp/agent/skills` and `AGENTS.md` are Nix store symlinks. Edit the source here.
- Live copies change only after `bf` (`sudo nixos-rebuild switch --flake .#framework`).

## Usage census

Source: `~/.omp/skill-usage.csv` (columns `timestamp,skill,path,session,cwd`).

- NEVER count `skill://<name>` in session logs: undercounts badly.
- Count rows per `skill`. Sessions: distinct `session`.
- `path` tells which file was read: `references/x` counts under the skill. A reference read on most loads belongs merged into `SKILL.md`.
- Last 30 days: filter `timestamp` before taking the top.
- Startup cost is the sum of names and descriptions (one list in every session). Body and reference bytes load only on use. Compare sizes separately.
- 0 reads can mean new skill. Check created date or file mtime before calling it unused.

## omp spot

```bash
omp spot FILE --json                 # default importance ranking
omp spot FILE --query "GOAL" --json  # rank by one question
```

- 0-1 per line, `null` for blanks, relative within one file. Never compare across files.
- Keep `--name` fixed across runs you compare.
- One call per query, run with `&` + `wait`. ~0.4 s each.
- Tabulate like this (`awk` numbering + `paste`), read with `:raw`:

```bash
jq -r '.scores[]|if .==null then "-" else (.*100|round|tostring) end' in.json | paste -d'|' - FILE
```

Query quality (measured on six skills, 2026-12-26):

- "specific rule a model would not follow" vs "generic advice": near-duplicates (rank r 0.82). "Generic" scored "do not weaken a failing test" 100. Do not cut from that column.
- "repeats something elsewhere" and "prevents a costly mistake" separate better. Still weak.
- **Cuts come from reading the file.** Spot only ranks attention.
- Score = importance, not correctness. Check versions, host lists, paths, line numbers, tool names against the repo.

Also check:

- What triggers the load: TTSR rules in `cli-agents/oh-my-pi/rules/`, extensions such as `extensions/deslop.ts` (runs at session stop after file writes). Fixing a trigger beats trimming text.
- Claude Code only syntax: `` !`git status` `` context lines do nothing under omp.

## Rewriting

Target: bullets, short lines, caveman voice. Keep every rule, flag, number, unit, path, exact error, and MUST/NEVER. Never invent abbreviations. No arrows in bullets: use `:` or a sentence.

### omp compress

```bash
omp compress FILE -o OUT.md   # isolated agent session, reports dropped claims
```

- Try it first on first-party skills: `omp compress a.md b.md -i -n 8` (or per file with `-o`).
- It applies `semantic-compression`: re-encode prose, not word deletion. Density gate: already dense or under ~10% smaller, keeps the original.
- NEVER compress frontmatter `description`: it is the retrieval trigger, matched against user phrasing. Check it is byte-identical afterward.
- Read every reported loss. Restore source or licence comments the draft dropped.
- Code blocks: compare before/after. Compress may turn tables into bullets or drop interactive transcripts. Verify every exact command or flag still appears.
- Compare byte counts and `grep -c '```'` (must be even and unchanged unless intended).

### Hand rewrite (already dense or already bulleted)

- One idea per line. Label + colon + facts: `- Failures: handle cases that can occur`.
- Move shared qualifiers up one level instead of repeating per bullet.
- Merge repeated rules into one line where each is needed.
- Prefer: keep list / remove list / check list over prose paragraphs.
- Drop generic advice a strong model already follows when no rule is lost. **Report every dropped rule, including those lost when merging reference files.**
- Delete a separate reference file only after moving its needed content, and fix inbound links.

## Verify after editing

Run from the repo root (an omp `cd -` can land elsewhere):

```bash
S=modules/home/programs/cli-agents/shared
out=$(nix-build --no-out-link -E "with import <nixpkgs> {}; callPackage ./$S/skills.nix {}")
wc -c $out/<skill>/SKILL.md
# relative links must resolve under $out/<skill>/
rg -o '\]\(((\.\./|references/)[^)#]*)' -r '$1' $out/<skill>/SKILL.md | while read l; do [ -e "$out/<skill>/$l" ] || echo "BROKEN $l"; done
git diff --check -- $S
rg -n '<deleted-file>' $S modules/home/programs/cli-agents/oh-my-pi   # dangling references
uv run --script modules/home/programs/cli-agents/oh-my-pi/rules/<rule>.test.py   # if a rule changed
```

- Frontmatter: starts with `---`, valid YAML. Quote descriptions containing `: `.
- Close: append newline (no missing final newline).
- Keep copyright/licence comments (`Source:`, `Adapted from`, CC BY, MIT).
- `gh code-search` does not exist: GitHub code search is `gh search code`. Verify any command you touch.

## Report

- Table per skill: before and after bytes, main change.
- List dropped rules with no replacement.
- Name checks run and results.
- Changes stay uncommitted unless the user asks.
- If you listed N findings, "do it" means all N.
