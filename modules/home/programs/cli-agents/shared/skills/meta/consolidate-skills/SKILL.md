---
name: consolidate-skills
description: "Use when merging, deduplicating, or retiring overlapping agent skills, or when a skill is missing, hidden, the wrong version, or needs relocating. To shorten or rank individual skills, use skill-audit."
---

# Consolidate Skills

- Goal: less startup context, no useful procedure lost.
- Default: audit and propose. Apply only approved changes.
- Imported skills stay unchanged, including attribution and update path.

## Choose the procedure

- Merge, generalize, or retire skills: [Merge review](references/merge-review.md)
- Approved bulk merge: [bulk merge procedure](references/merge-review.md#bulk-merges)
- Missing skills, wrong versions, hidden entries, dotfiles-nix wiring: [Discovery](references/discovery.md)
- Project-local relocation, only when requested: [Relocation](references/relocation.md)

## Inventory and propose

1. Resolve roots and symlink targets. Record names, descriptions, ownership, resources, inbound references. Installed copies are not separate skills.
2. Read complete bodies and relevant resources. Compare intent, prerequisites, procedure, safety boundaries, not only names. No usage data means unknown use. Tool missing locally may still be useful remotely.
3. Prefer a managed survivor or new managed root. Keep project-specific skills global unless user asks. Suggest dotfiles-nix targets separately with exact paths; do not move consolidations there by default.
4. Per family, show: sources, destination, retained facts, contradictions, proposed deletions, reference routes. Keep different intents or permission boundaries separate.
5. Measure name/description bytes separately from root-plus-required-reference bytes. Never label byte estimates as tokens. Directory grouping alone saves no startup context.

- Report savings and tradeoff, including rare cases that get harder to find.
- Add **Suggested dotfiles-nix merges** section when applicable.
- **Stop until mutations are approved.**

## Apply and verify

- Back up complete source directories. Preserve unrelated work.
- Use the managed-skill API. Never edit generated or store-backed copies, or restricted user-authored roots.
- Keep roots short. Variant details go in directly linked references with reading conditions. Retain exact flags, errors, ordering, restoration requirements.
- Update inbound links and registrations.
- Before retiring originals, verify frontmatter, unique names, resources, attribution, effective discovery. A repository edit is not an installed update.
- Test ordinary, rare-gotcha, and adjacent-unrelated prompts. A routing simulation is not runtime discovery. Never execute dangerous examples as a documentation test.
- Report measured startup and activation deltas, changed paths, blocked cutovers.
- No commit, push, rebuild, or config activation unless requested.

<!-- Sources: https://agentskills.io/specification ; https://platform.claude.com/docs/en/agents-and-tools/agent-skills/best-practices ; https://agentskills.io/skill-creation/evaluating-skills -->
