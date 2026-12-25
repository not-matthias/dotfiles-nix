---
name: personal-notes
description: "Save notes, ideas, problems, journal entries, and research to the personal Obsidian vault (personal-vault-v3). Use when the user asks to 'save note', 'save to notes', 'write to personal notes', 'save to daily notes', 'note this down', or wants to persist findings/analysis to their personal vault."
license: MIT
---

# Personal Notes

Save notes to the user's personal Obsidian vault, `personal-vault-v3`. CodSpeed work notes go in the `codspeed-notes` vault instead.

## Workflow

1. Find the vault: `VAULT_ROOT="$(zoxide query personal-vault-v3)"`.
2. Read `$VAULT_ROOT/AGENTS.md`. It is the source of truth for where a note goes, file names and frontmatter.
3. Search the vault for a note on the same topic. Extend it if there is one.
4. Write the note. Follow the routing rules: first match wins.
5. For a dated note, add one bullet with a wikilink to today's daily note. `.scripts/daily-note.fish` creates that note and prints its path.
6. Commit only the files you changed, with a semantic message such as `docs: add chair research`. Do not push unless the user asks.
7. Tell the user the path.

## Content

- Start with a `# Title` heading, after the frontmatter.
- Say why the note exists, not only what was found.
- Distill the key findings of a conversation. Do not dump the conversation.

## Old Vault

`personal-vault-v2` is a read-only archive. Search it for old notes, but never write to it.
