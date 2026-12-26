---
name: commit-conventions
description: "Use before making any git commit: message format, body, and what never to include."
---

<!-- Source: https://github.com/mitsuhiko/agent-stuff/blob/main/skills/commit/SKILL.md -->

## Format

`<type>(<scope>): <summary>`

- `type` REQUIRED: `feat`, `fix`, `docs`, `refactor`, `chore`, `test`, `perf`
- `scope` OPTIONAL: short noun for affected area, e.g. `api`, `parser`, `ui`
- `summary` REQUIRED: imperative, <= 72 chars, no trailing period

## Notes

- Always write a body, unless trivially obvious (e.g. typo).
- Body: what changed, why, approach, notable decisions. Reader of `git log` must understand it without the diff.
- Do NOT include `Co-Authored-By:` trailers or AI attribution (e.g., "Generated with Claude Code" or "Made-with: Cursor") in commit messages.
- Do NOT include breaking-change markers or footers.
- Do NOT add sign-offs (no `Signed-off-by`).
- Only commit; do NOT push.
- Unclear whether a file belongs: ask the user.
- User gives paths or globs: commit only those. Freeform text: shapes scope, summary, and body.

## Examples

Good, specific about *why*:
```
fix: keep keyboards and mice awake despite powertop autosuspend
fix(ida-pro): fix plugin loading errors for bindiff and binsync
fix: pin docker container images to specific versions instead of latest
fix: tune ZFS txg_sync and zrepl retention to reduce CPU overhead
feat(niri): add shortcuts for focusing on columns
```

Bad, vague or restates the diff:
```
feat: update config
fix: fix bug
feat: add foo Nix package with extension system
chore: update flake
fix: soulsync stuff
```

<!-- Reference: https://github.com/HazAT/pi-config/blob/main/skills/commit/SKILL.md -->
