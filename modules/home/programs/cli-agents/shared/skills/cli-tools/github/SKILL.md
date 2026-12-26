---
name: github
description: "Use whenever working with GitHub — PRs, issues, CI runs, review comments, unresolved threads, code search, embedding screenshots/images in issues or PRs, or any `gh` CLI / GraphQL query."
---

<!-- Source: https://github.com/mitsuhiko/agent-stuff/blob/main/skills/github/SKILL.md -->

# GitHub Skill

- Use `gh` CLI.
- Outside a git directory: pass `--repo owner/repo` or a URL.

## PR Review Comments

- All comments: `gh api repos/owner/repo/pulls/55/comments`. REST has no `isResolved` field.
- Unresolved only: bundled script. Skips resolved and outdated threads, handles pagination:

```bash
uv run <skill-dir>/scripts/unresolved-pr-comments.py <owner> <repo> <pr-number>         # exclude bots (default)
uv run <skill-dir>/scripts/unresolved-pr-comments.py <owner> <repo> <pr-number> --bots  # include bot comments
```

## Attaching Screenshots

- Images and videos: `--attach` on `gh issue create|edit|comment` and `gh pr create|edit|comment`.
- Never commit screenshots to the repo or an `assets` branch.
- Reference local path in body file, attach same path. gh rewrites the reference:
```markdown
![Login error](.agents/login.png)
```
```bash
gh pr create --title "..." --body-file .agents/body.md --attach .agents/login.png
```

- Path string must match exactly in body and `--attach`. Otherwise gh appends a second copy.
- No body flag: `gh pr edit 55 --attach x.png` appends to existing body.
- Alt text for appended files: `--attach './x.png#Alt text'`. Referenced files keep Markdown alt text.
- Video player: only when `![](path)` is alone in its paragraph.
- Write body with a file tool, not a Python string in omp eval. Eval rewrites lines starting with `!`.

Verify images render (issues endpoint works for PRs too):
```bash
gh api repos/owner/repo/issues/55 -H "Accept: application/vnd.github.html+json" --jq .body_html | grep -o '<img' | wc -l
```
