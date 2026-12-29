---
name: spec
description: "Use when the user wants a personal spec for a change they have already chosen, in any repo: \"write a spec\", \"create a spec for this\", \"spec this out\", \"update the spec\". Writes a minimal, bullets-only local Markdown file, asks all open questions at once, and opens it on the right in Tern. Not for CodSpeed team specs in Linear (use write-spec), nor for exploring a vague idea (use brainstorm)."
---

# Spec

A short local file the user agrees on before the code exists. NEVER post it to Linear, GitHub or another service.

## Workflow

- Read the code the change touches. Check every claim about current behavior.
- Write the spec to `.agents/docs/YYYY-MM-DD-<slug>-spec.md`, or edit the existing one in place. Then open it (see below).
- Ask all open questions at once with the question tool, recommended option preselected. Ask only what the user must decide.
- Put the answers into What and How, and remove the answered questions.
- Delete every bullet the user does not need to agree on the change or build it.
- Reply with the path and any open questions. Do not implement until asked.

## Format

```markdown
# <Outcome in a few words>

## What
- <What changes>
- Not included: <what a reader would wrongly expect>

## Why
- <The problem>

## How
- <A part of the design, or a decision and its reason>
- Risk: <what can go wrong>, <how it is handled>

## Open questions
- <Question> Recommendation: <option>
```

- Only these four headings. Leave out Open questions when there are none.
- Only flat bullets under them: no paragraphs, tables, diagrams, numbered lists or nested bullets. A code block only when an exact signature or format is the decision.
- One idea per bullet, one or two short sentences. Exact names and numbers.
- `Not included:` and `Risk:` bullets are optional. A rejected alternative, migration or rollout step is a How bullet, only when it matters.
- Final design only, no history.

## Open in Tern

Only when `TERM_PROGRAM=tern`. NEVER open a spec that is already open: its block shows later edits.

```bash
f=$(realpath "$SPEC")
if ! tern inspect --json | jq -e --arg f "$f" 'any(.. | objects; .file? == $f)' >/dev/null; then
  id=$(tern open --json --split down "$f" | jq -r '.blocks[0]')
  tern move "$id" right-of "$TERN_PANE"
fi
```

Do not use `tern open --split right`: `tern move` may not find its block.
