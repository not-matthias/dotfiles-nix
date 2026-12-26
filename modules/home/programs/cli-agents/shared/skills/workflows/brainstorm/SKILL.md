---
name: brainstorm
description: Interactive brainstorming and planning skill. Use when the user wants to brainstorm, plan, spec out, or think through an idea — whether it's a software feature, a project, a business idea, or anything else. Triggers on /brainstorm, "let's brainstorm", "help me plan", "spec this out", "I want to build X but not sure how", "help me think through", "design X with me". Asks structured questions in adaptive rounds, explores the codebase when relevant, and produces a plan with task breakdown saved to .agents/docs/.
---

# Brainstorm

Turn a vague idea into a concrete, actionable plan through structured questioning.

## Rules

- **ALWAYS ask through the available structured question tool** (e.g. `ask` or `AskUserQuestion`). NEVER dump questions as plain text.
- **Every question MUST include concrete suggestions as options**, grounded in project context when possible. NEVER ask a bare open-ended question.
- **Don't over-ask.** 2-4 rounds, typically 3; already-detailed initial prompt may need only 1-2.
- **Don't repeat back everything the user said.** Brief summaries between rounds to confirm direction, not exhaustive recaps.
- **Code previews**: use the question tool's code-preview capability when available; otherwise put concise code in the relevant option descriptions.
- **Keep the plan concise**, skimmable. Prefer bullets over paragraphs.

## Workflow

### Phase 1: Understand the Topic

From the initial prompt, determine:
- **Domain**: code in current project, new project, non-technical idea, or something else.
- **Clarity level**: how well-defined the idea already is. One-liner needs more discovery than detailed brief.

Topic relates to current codebase: explore relevant files BEFORE asking (architecture, existing patterns, related modules). Questions should reference actual file paths, existing patterns, real constraints.

### Phase 2: Ask Questions in Adaptive Rounds

Max 3-5 questions per round. Respect the client's per-call question limit; split into multiple calls if needed.

#### Round 1: Scope and Goals
Establish the big picture. Example areas:
- Core goal / problem being solved
- Audience (users, team, self)
- What success looks like
- Rough scope (MVP, full feature, exploration)
- Hard constraints (tech stack, timeline, budget, compatibility)

#### Round 2+: Drill Into Gaps
Each follow-up round:
1. Summarize what's established so far in 1-2 sentences
2. Ask about remaining gaps

Common follow-up areas:
- **Technical approach**: architecture, data model, API design, storage
- **Behavior details**: edge cases, error handling, user flows
- **Integration**: fit with existing systems/code
- **Prioritization**: must-have vs nice-to-have
- **Non-obvious decisions**: things the user might not have considered

Stop asking when:
- All major decisions are covered
- Remaining unknowns are implementation details (figure out during coding)
- 2-4 rounds done (avoid fatigue)

#### Question Quality

**Good**: "Where should we store user preferences?" with options like:
- SQLite database (simple, local, no server needed)
- JSON file in ~/.config/ (XDG standard, human-editable)
- Cloud sync via existing API (if you have one)

**Bad**: "How do you want to handle storage?"

Options:
- Lead with the recommended option when you have a clear opinion
- 2-4 per question, scaled to complexity: simple yes/no: 2; complex architectural choice: 3-4 with tradeoffs
- Each needs a short label AND a description explaining tradeoffs
- Include code previews when comparing code approaches, UI layouts, or architecture diagrams
- "Other" is always implicit; don't waste a slot on it

### Phase 3: API / Code Design (Code-Related Topics Only)

Software feature: iterate on design before generating the final plan. Non-code topic: skip this phase entirely.

1. **Propose 2-3 design options** via the question tool, each showing concrete code in the project's language.
2. **User picks and refines**: may pick one, mix parts of several, or say "none of these, try X instead."
3. **Iterate**: update from feedback, present the revision, ask if anything else needs changing. Repeat until the user is satisfied.
4. **Lock it in**: approved design becomes part of the plan document.

Sketch whatever is most relevant, e.g.:
- **API endpoints**: route definitions, request/response shapes
- **Type definitions**: structs, enums, interfaces
- **Function signatures**: public API surface with argument and return types
- **Module structure**: which files/modules exist, each one's responsibility
- **Data model**: schema, relationships, key fields

Guidelines:
- Keep sketches rough: shape, not implementation. No function bodies unless the logic IS the design decision.
- When options differ meaningfully, highlight the differences in each description; don't make the user diff code blocks mentally.
- 1-3 iterations typical. Past 3, scope might be too big: suggest splitting.
- User says "looks good" or "let's go with this": stop iterating, move to the plan.

### Phase 4: Generate the Plan

After all rounds (and any design iteration), produce a plan document with this structure:

```markdown
# [Plan Title]

> One-sentence summary of what this plan covers.

## Goal
What we're building/doing and why.

## Scope
What's in scope and what's explicitly out of scope.

## Approach
High-level description of the chosen approach. For complex decisions, briefly note why this approach was chosen over alternatives.

## Design Decisions
Key decisions made during brainstorming, with brief rationale for each.
(Only include non-obvious decisions — skip anything self-evident.)

## API / Code Design
(Include ONLY for code-related brainstorms. Contains the agreed-upon code sketch from Phase 3.)
The finalized type definitions, function signatures, API shape, or module structure.

## Tasks
Ordered implementation checklist. Each task should be concrete and actionable.

- [ ] Task 1: Description
- [ ] Task 2: Description
- [ ] ...

## Risks and Open Questions
(Include this section ONLY if the brainstorm revealed significant uncertainty, unknowns, or risks. Omit for straightforward plans.)
```

### Phase 5: Save

Save to `.agents/docs/YYYY-MM-DD-<slug>.md`: today's date, short kebab-case slug derived from the plan title.

Tell the user where the file was saved, with a brief plan summary.
