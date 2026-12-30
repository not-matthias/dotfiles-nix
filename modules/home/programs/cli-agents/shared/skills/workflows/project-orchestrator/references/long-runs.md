# Long runs: overnight work and many sessions

## Take over or resume

1. Run `date`, `git fetch` and `gh pr list`. Compare with the last ledger entry.
2. Find the live sessions: `agent://peers?all`. The ones in the ledger may be gone, others may be new.
3. Look first for finished work that only waits for someone to land it.
4. Every PR gets one owner and one reviewer. Ask before you assign: somebody may already have it.

## Keep it moving

- Send all orders for a worker in one message. Write the assignment into the ledger only after it was delivered.
- An idle worker gets the next item of the batch. Nothing left: close it. Do not invent work.
- A question from a worker while the user is away: answer it when the choice is reversible and within the policy, and list it in the report. Otherwise park the item.
- Give every run a time limit. Iterate on a small input, and do the full run once at the end.
- A worker that ignores messages may not have received them. Check its session before you call it stuck.
- Before you repeat a number from a worker, ask what the check skipped. Report passed and skipped apart.

## Disk and memory

- Check `df -h`, `free -g` and `/proc/pressure/memory` before each wave and every 30 minutes. Memory is usually the limit, not CPU.
- After a landing, all workers rebuild at once. Limit heavy builds across all workers, not per worker.
- `/tmp` and `/dev/shm` can be RAM. Files there, and their trash, use memory.
- Disk falling fast is often captures or logs, not builds. Find the big recent files first.
- Low disk: stop new builds, ask each owner to clean the exact paths you name, then tell them to continue. NEVER delete another worker's files or the build directory of a running check.

## Pause or stop

- "Stop X" covers X only. If the order can also mean everything, say which sessions close and which continue before you act.
- Do not interrupt a commit, rebase, push or deploy.
- Before closing a session: its commits are pushed or its changes saved, and the ledger names the next step.
