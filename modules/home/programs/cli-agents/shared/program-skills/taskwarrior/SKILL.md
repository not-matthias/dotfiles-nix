---
name: taskwarrior
description: "Use when creating, organizing, updating, reviewing, or implementing Taskwarrior tasks and projects. Covers project confirmation, concise titles, detailed annotations, dependencies, and picking work to implement."
---

# Taskwarrior

## Organize

- Almost every task belongs to a project. Reuse existing ones. No project only when task truly stands alone.
- **New project: always ask first.** Propose short name and scope, wait for approval. A new `project:` value creates the project implicitly, so it needs approval too.
- Before adding: inspect `task projects`, relevant tasks, and active context. Check completed tasks for duplicates when needed. Outside the context: `rc.context=`.
- Title is the `description` field: concise, names target and outcome, e.g. `Deploy Navidrome on Framework server`.
- Details go in annotations: `task <uuid> annotate 'Details'`.
  - **What:** scope, context, desired result
  - **How:** approach, constraints, verification
  - Do not repeat the title. Separate known requirements from proposals and open questions.
- Never invent deadlines, priorities, tags, or requirements.

## Split

- Independently actionable outcomes: separate tasks, same project. Small steps: annotations.
- No native sub-tasks. Dotted subprojects only when useful and approved.
- `depends:<prerequisite-uuid>` only for real blocking, not for parenthood or similar topic.
- Use UUIDs. Numeric IDs change.

## Add and verify

1. Inspect projects, context, relevant tasks.
2. Confirm new project names and anything else the user wants to confirm.
3. `task rc.context= add project:<approved-project> 'Short title'`
4. Get UUIDs from a scoped JSON export. Add annotations and dependencies.
5. Read back: `task rc.context= project:<approved-project> export`. Check descriptions, annotations, status, project, dependency UUIDs.
6. Report project and task IDs. Recording a task does not authorize doing it.

- Never edit the database directly.
- No done, delete, or remote sync unless requested.
- Command failed midway: inspect saved state, resume without duplicates.

## Implement

- `task rc.context= project:<project> status:pending export`. Read annotations and dependencies first.
- Skip Triage and Backlog unless requested. Taskwarrior Web: untagged, unstarted pending is Triage; `backlog` tag is Backlog. Pending does not mean Todo.
- Leave skipped tasks unchanged. Respect blockers and exclusions.
- Implement only the stated outcome. Unclear: ask.
- Verify changed behavior and report it. Mark done only when the user authorizes it.

## Repository integration

- Lives in `shared/program-skills/taskwarrior/`. Registered via `programs.cli-agents.programSkills` only when `programs.taskwarrior.enable` is true.
