---
description: Edit omp skills, rules, agents, and extensions in dotfiles-nix, not their Home Manager targets
condition: '^'
scope:
  - 'tool:edit(**/.omp/agent/skills/**)'
  - 'tool:write(**/.omp/agent/skills/**)'
  - 'tool:edit(**/.omp/agent/rules/**)'
  - 'tool:write(**/.omp/agent/rules/**)'
  - 'tool:edit(**/.omp/agent/agents/**)'
  - 'tool:write(**/.omp/agent/agents/**)'
  - 'tool:edit(**/.omp/agent/extensions/**)'
  - 'tool:write(**/.omp/agent/extensions/**)'
  - 'tool:edit(**/.omp/agent/AGENTS.md)'
  - 'tool:write(**/.omp/agent/AGENTS.md)'
  - 'tool:edit(**/.omp/agent/keybindings.yml)'
  - 'tool:write(**/.omp/agent/keybindings.yml)'
interruptMode: always
---

These files are Home Manager links into the Nix store: edits fail or are lost on
the next activation. Edit the source in dotfiles-nix under
`modules/home/programs/cli-agents/` (`oh-my-pi/` for rules, extensions, and
keybindings; `shared/` for `AGENTS.md` and shared skills). Managed skills in
`~/.omp/agent/managed-skills/` are not affected; use `manage_skill` for them.
