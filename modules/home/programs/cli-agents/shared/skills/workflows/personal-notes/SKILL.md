---
name: personal-notes
description: "Save notes, ideas, problems, journal entries, and research to the personal Obsidian vault (personal-vault-v3). Use when the user asks to 'save note', 'save to notes', 'write to personal notes', 'save to daily notes', 'note this down', or wants to persist findings/analysis to their personal vault."
license: MIT
---

# Personal Notes

Target: user's personal Obsidian vault, `personal-vault-v3`. CodSpeed work notes: `codspeed-notes` vault instead.

## Workflow

1. Find vault: `VAULT_ROOT="$(zoxide query personal-vault-v3)"`.
2. Read `$VAULT_ROOT/AGENTS.md`: source of truth for note location, file names, frontmatter.
3. Search vault for note on same topic; extend if found.
4. Write note. Follow routing rules: first match wins.
5. Dated note: add one bullet with wikilink to today's daily note. `.scripts/daily-note.fish` creates the daily note, prints its path.
6. Commit only files you changed, semantic message, e.g. `docs: add chair research`. Do not push unless user asks.
7. Tell user the path.

## Content

- Start with `# Title` heading, after frontmatter.
- Say why note exists, not only what was found.
- Distill conversation's key findings; do not dump conversation.

## Old Vault

`personal-vault-v2`: read-only archive. Search for old notes; never write to it.
