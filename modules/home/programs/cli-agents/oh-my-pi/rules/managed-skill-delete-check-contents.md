---
description: Inspect and back up a managed skill before deleting it
condition: '"action"\s*:\s*"delete"'
scope:
  - 'tool:manage_skill'
interruptMode: always
---

`manage_skill` delete removes the whole skill directory and keeps no backup.
Before deleting, list the full directory under `~/.omp/agent/managed-skills/<name>/`:
a short or junk `SKILL.md` can still route to many `references/*/guide.md` files.
Check inbound `skill://<name>` links from other skills. Copy the directory to
`~/.omp/agent/managed-skills.old/<date>-<reason>/` first, then delete.
