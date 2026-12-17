---
description: Do not poll with sleep followed by a status check; block on the job instead
condition: '\bsleep\s+\d+(?:\.\d+)?[smh]?\s*(?:;|&&)\s*(?:tail|cat|ls|pgrep|ps|gh|curl)\b'
scope:
  - 'tool:bash'
interruptMode: always
---

Do not sleep for a guessed time and then check status. It either wastes the
wait or checks too early. Block on the event instead:
- A local job you started: the `wait` tool, or `pidwait -p <pid>` with a timeout.
- A GitHub run: `gh run watch <id> --exit-status`.
- A log marker: `timeout 600 bash -c 'until grep -q DONE log; do sleep 5; done'`.
