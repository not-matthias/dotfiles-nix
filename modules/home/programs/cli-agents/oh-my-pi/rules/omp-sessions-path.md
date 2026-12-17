---
description: Read omp session logs from ~/.local/share/omp/sessions, not the stale ~/.omp/agent/sessions
condition: '\.omp/agent/sessions\b'
scope:
  - 'tool:bash'
  - 'tool:read'
  - 'tool:grep'
  - 'tool:glob'
  - 'tool:eval'
interruptMode: always
---

omp session logs live in `~/.local/share/omp/sessions/`. `~/.omp/agent/sessions/`
only holds sessions up to August 2026, so counts or searches over it miss recent
work. Use the new path, or the `archive` namespace in eval.
