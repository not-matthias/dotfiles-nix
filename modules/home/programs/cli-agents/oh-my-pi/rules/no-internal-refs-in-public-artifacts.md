---
description: Keep .agents paths and Slack or Notion links out of commits, PRs, and issues
condition:
  - '\b(?:gh\s+(?:pr|issue)\s+(?:create|edit|comment)|git\s+commit)\b[^;&|]*?(?:(?<![\w.-])\.agents/|[\w-]+\.slack\.com/|notion\.(?:so|site)/)'
  - '\.commit\((?:[^()]|\([^()]*\))*?(?:(?<![\w.-])\.agents/|[\w-]+\.slack\.com/|notion\.(?:so|site)/)'
scope:
  - 'tool:bash'
  - 'tool:eval'
interruptMode: always
---

Commit messages, PR and issue bodies, and comments are public. Do not reference:

- `.agents/` files: they are gitignored scratch space that readers cannot see.
  Describe the finding itself.
- Slack threads or Notion pages: they are internal. Describe the technical
  problem generically and cite only public sources. If an internal reference
  seems necessary, ask the user first.
