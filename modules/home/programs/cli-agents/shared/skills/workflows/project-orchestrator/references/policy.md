# Policy format

## Where it lives

`scripts/policy.sh` uses the first one it finds:

1. `<git common dir>/info/orchestrator.md`: private, never committed, shared by all worktrees. For team repositories.
2. `ORCHESTRATOR.md` on the remote's default branch. For the user's own repositories.

A copy only in a branch or the working tree has no effect, so a change cannot grant itself permission.

## Actions

| Action | Covers |
|---|---|
| `push-branch` | Push a feature branch |
| `open-pr` | Open or edit a PR |
| `reply-and-resolve` | Answer bot review comments and resolve bot threads in the user's name. People always need approval |
| `merge` | Merge a PR into the default branch |
| `push-main` | Push commits directly to the default branch |
| `force-push` | Rewrite a pushed feature branch |
| `update-deps` | Change locked dependency versions |
| `deploy:<target>` | Activate a version on a machine or environment |
| `migrate-data` | Change a schema or stored data |
| `cleanup` | Delete merged worktrees and branches of this batch |
| `spend` | Start paid or shared resources: cloud runners, GPUs, model batches |

Add project-specific actions when needed. Leave out what the user did not decide: it stays `ask`.

## Across repositories

A project that ships through another repository can name that deploy in its own policy, e.g. `deploy:pc`. This overrides the other repository's `ask` only when the deploy activates nothing except this project's change. It never overrides `never`.

## Writing one

1. Read how the project ships: CI, branch protection, deploy commands, recent history.
2. Ask the user for each level in one form, `ask` preselected. NEVER choose `auto` for them.
3. Take every command from the repository. Leave out sections that do not apply.

```markdown
# Orchestrator policy

Used by the `project-orchestrator` skill. Actions that are not listed: ask.

| Action | Level | Conditions |
|---|---|---|
| `merge` | auto | Required checks pass |
| `deploy:prod` | ask | |

## Required checks
- `<command>`: <when it applies>

## Deploy: prod
- Command: `<command>`
- Health check: `<command>`, expect <result>
- Rollback: `<command>`

## Limits
- <parallel workers, paid jobs, quiet hours>

## Decisions
- <rule from an answer of the user>. Why: <their reason, if given>
```
