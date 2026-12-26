---
name: pr-description
description: "Use when writing or updating a pull request title or description, including after rebases, new commits or scope changes."
---

# PR description

Compact. Only what the reviewer needs and cannot get from the diff.

## Content

- First line `**TLDR:**`: problem and fix in plain terms, main caveat in parentheses. No separate summary.
- Then short bullets: each change with its measured effect. Explain mechanism only when needed to judge correctness.
- Call out behavior changes, risks, dependencies on unmerged work.
- Visible UI change: screenshot for static results, short video for interactions. Before/after only when it helps comparison.
- New or changed command, script, flag, or tool output: `## Example` with exact command and real output from final code. Trim with `...`. Shorten store hashes, home paths, tokens. Say where it ran when that explains gaps.
- Other evidence only when it proves something: numbers, failing run, issue, dependent PR. Link inline.
- Numbers: measured on final code, input named. No estimates, superseded figures, or anything CI shows.
- Last line: issue reference, if any.

## Length

- About 10 bullets, 150 words, excluding links and code. More only for a real multi-part PR.
- Single change: flat bullets. Several independent changes: short bold label per group.
- Cut any sentence the reviewer would not miss.

## Updating

PR changed (rebase, new commits, scope): rewrite body to match current diff. Remove stale numbers, steps, claims. No revision log.

## Recording demos

1. **Browser (default for web UI):** reuse the project's Playwright automation.
   - [`recordVideo`](https://playwright.dev/docs/videos) before creating the page. Set explicit viewport and video sizes. Await `context.close()` to flush the file.
   - Or [Playwright CLI](https://github.com/microsoft/playwright-cli/blob/main/skills/playwright-cli/references/video-recording.md), if installed version supports it: `playwright-cli video-start .agents/demo.webm --cursor`, run the flow, `playwright-cli video-stop`.
2. **Desktop or native UI:** OBS window capture. On Niri: [PipeWire/portal source](https://niri-wm.github.io/niri/Screencasting.html). Full desktop only when behavior crosses windows.
3. **CLI/TUI:** [VHS](https://github.com/charmbracelet/vhs). `.tape` with `Output demo.mp4`, real commands, readable pauses. Run `vhs demo.tape`.

- One real scenario on final code, 10-30 seconds. Clear initial state, action, result. Pause on the result. No setup or idle time.
- Test data only. Hide notifications, credentials, private content. Never fake behavior with overlays or edited frames.
- Watch the clip before attaching: legible, well paced, proves the claim, leaks nothing.
- Prefer H.264 MP4; WebM works. Under 10 MB on free plans, 100 MB on paid. [Media limits](https://docs.github.com/en/get-started/writing-on-github/working-with-advanced-formatting/attaching-files).
- Never commit the video. [Attach it](https://docs.github.com/en/github-cli/github-cli/attaching-files-with-github-cli) with `--attach`, or drag into the PR editor. Keep the reference alone in its paragraph so it renders as a player.

## Example

```markdown
**TLDR:** Large uploads pushed log ingestion past the worker's memory limit. The parser now streams records and the indexer batches writes.

**Parser**
- Stream records instead of loading the whole file.
- 2 GB upload: peak RSS 6.1 → 0.4 GiB, same output.

**Indexer**
- Batch writes per 10k records instead of per record.
- Same upload: 340 s → 95 s.

**Review notes**
- Records with duplicate ids now keep the first one instead of the last (changes one snapshot).
- Depends on example/storage#42, which is not merged yet.

Closes #123
```
