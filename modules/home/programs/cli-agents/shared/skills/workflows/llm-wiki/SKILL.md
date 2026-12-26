---
name: llm-wiki
description: Build a comprehensive, LLM-friendly Obsidian wiki for any codebase using parallel subagents. Use when the user asks to "document the repository", "build a wiki", "create a knowledge base", "generate docs for the whole project", or wants an LLM-navigable map of a codebase. Produces atomic, interlinked notes with YAML frontmatter, Mermaid diagrams, and a graph-view-ready structure.
license: MIT
context: fork
---

<!-- Source: Original work -->

# LLM Wiki Builder

Build an Obsidian wiki covering an entire codebase, navigable by any LLM or developer: atomic, interlinked markdown notes, YAML frontmatter, flat folders, Map-of-Content (MOC) index.

## Prerequisites

- Agent tools required: `read`, `write`, `find`/`search`, `agent`/`task` (parallel subagents)
- Codebase SHOULD have a manifest (`Cargo.toml`, `package.json`, `go.mod`, `pyproject.toml`, etc.) or discoverable module structure
- Obsidian needed only to view the graph, not to build the wiki

## Output Structure

```
<target-dir>/                 # user-specified or .agents/wiki/
├── index.md                  # Main entry point (MOC)
├── glossary.md               # Shared terminology
├── log.md                    # Prepend-only build log
├── .obsidian/                # Graph view config (optional)
├── architecture/             # System-level design notes
├── modules/                   # One note per crate/package/module
├── concepts/                  # Domain concepts and patterns
├── guides/                    # How-to guides
└── reference/                 # Reference material (APIs, existing docs, links)
```

Adapt folder names to project: Rust workspace `crates/`, monorepo `packages/`, Python `modules/`. Keep 5-7 top-level folders.

## Workflow

### Step 1: Research Best Practices (web_search)

Search current best practices:

- "Obsidian wiki codebase documentation structure best practices"
- "LLM friendly documentation knowledge base best practices"

Apply:

- Three-layer architecture: codebase is source of truth; wiki is agent-maintained markdown; schema (CLAUDE.md) co-evolves
- Atomic notes: one concept/crate/component per note
- Flat structure: 5-7 top-level folders, MOC index notes instead of deep nesting
- YAML frontmatter on every note: `title`, `type`, `tags`, `related`, `last_updated`
- `[[wikilinks]]`: bidirectional, for graph view; link liberally
- Mermaid diagrams: architecture, data flow, sequence
- Concise + structured: LLMs perform better with focused context

### Step 2: Scout the Repository (inline, before fan-out)

**Do NOT skip scouting.** Fan-out needs the full work-list.

1. Read root manifest: identify all workspace members/packages
2. `read` each top-level directory: map structure
3. Read existing docs: `AGENTS.md`, `CLAUDE.md`, `README.md`, `docs/*.md`, `.github/copilot-instructions.md`
4. Read project-level architecture docs, if any

Record:
- Full list of modules/crates/packages to document
- Key architectural facts and constraints
- Existing documentation to synthesize

### Step 3: Write Shared Context File

Write markdown to a **normal relative path** within the project (e.g. `<target-dir>/_shared-context.md`). Include:

- Mission statement
- Best practices summary (from Step 1)
- Wiki folder structure
- Note template (see [references/note-template.md](references/note-template.md))
- Full list of modules to document
- Key architecture facts and constraints

> **Gotcha**: Do NOT use `local://` URIs for this file. Some tooling creates a literal `local:` directory (with the colon) that Python `os.path.expanduser` cannot resolve. Pass subagents the absolute path.

### Step 4: Fan Out — Wave 1 (parallel subagents)

Group modules into 6-9 task groups by subsystem (adjust to repo size, see Scale Guidelines). Each subagent:

1. Reads source (manifest, `lib.rs`/`mod.rs`/`index.ts`/`__init__.py`, AGENTS.md, tests)
2. Writes wiki notes directly to disk with `write`
3. Returns structured summary (notes written, modules documented, key types found)

**Task groups** (adapt to language):

- Core types/IR: central data structures, domain model
- Compilers/lifters: translation pipelines
- Analysis tools: slicers, analyzers, passes
- CLI + tests + guides: entry points, test suites, user guides
- Foundational crates: binary parsing, config, utilities
- Legacy/alternative implementations: older versions, excluded modules
- Project-level packages: FFI bindings, external tools, generators
- Existing docs synthesis: read all `docs/*.md`, write architecture + concept notes

Each subagent prompt must include:
- Shared context (file path to read)
- Repo root and wiki output directory (absolute paths)
- Exact list of modules to document
- Instruction to use `[[wikilinks]]` and the note template
- Instruction to write notes to disk and return a summary

### Step 5: Write Index, Glossary, Log (inline)

After Wave 1 returns, write:

**index.md** — main MOC:
- "What is this project?" (1 paragraph)
- "Start Here" section (5-6 entry-point links)
- Category sections linking to all notes
- Statistics (note count, category counts)

**glossary.md** — shared terminology:
- Tables grouped by category (core terms, domain terms, build terms)
- Each term links to its relevant note via `[[wikilink]]`

**log.md** — prepend-only build log:
- `[YYYY-MM-DD]` summary: what was done, decisions, coverage, quality stats

**.obsidian/** config (optional, for graph view):
- `app.json`: `alwaysUpdateLinks: true`, `useMarkdownLinks: false`
- `core-plugins.json`: enable graph, backlink, outgoing-link, tag-pane
- `graph.json`: color groups per folder, force layout settings

### Step 6: Audit and Fix (inline)

1. **Missing modules**: Compare manifest members vs wiki notes. Add stubs for quarantined/excluded modules explaining their status.
2. **Broken wikilinks**: Regex scan all notes for `[[target]]` links that don't resolve to a note. Create the missing note (if a real concept) or correct the link.
3. **Frontmatter**: Every note starts with `---` YAML frontmatter.
4. **Summary**: Every note (except index/log) has a `## Summary` section.

> **False positive**: Literal `[[wikilinks]]` in backticks (e.g. log.md describing the syntax) appear as broken links. Filter these out.

### Step 7: Cleanup and Report

- Remove temp file `_shared-context.md`
- Report final stats:

| Metric | How to count |
|--------|-------------|
| Total notes | `find <dir> -name '*.md' \| wc -l` |
| Wikilinks | `grep -roh '\[\[[^]\|#]*' <dir> --include='*.md' \| wc -l` |
| Mermaid diagrams | `grep -r '```mermaid' <dir> --include='*.md' \| wc -l` |
| Broken links | Should be 0 after audit |

## Note Template

Every note MUST follow this format. Full template: [references/note-template.md](references/note-template.md). `.obsidian/` config files: [references/obsidian-config.md](references/obsidian-config.md).

```markdown
---
title: <Note Title>
type: <architecture | module | concept | guide | reference>
tags: [list, of, tags]
related: ["[[other-note]]", "[[another-note]]"]
last_updated: YYYY-MM-DD
---

# <Title>

## Summary
One paragraph summary.

## Details
... (technical content, code blocks, Mermaid diagrams)

## Key Types / APIs
- `TypeName` - brief description

## Relationships
- Links to related notes via [[wikilinks]]
```

## Scale Guidelines

| Repository size | Subagents | Notes per agent |
|----------------|-----------|-----------------|
| < 10 modules | 3-4 | 2-3 |
| 10-30 modules | 6-9 | 3-5 |
| 30-60 modules | 9-12 | 4-6 |
| 60+ modules | 12-15 | 4-6 (split by subsystem) |

## Common Issues

- **Subagents write to relative paths instead of wiki directory**: Pass absolute paths in the prompt. Verify all files after Wave 1.
- **Notes too shallow (summary only, no technical detail)**: Subagent prompts must explicitly say to "read src/lib.rs or mod.rs first, then key modules" and to capture "key types/structs/enums, public API surface, design patterns, invariants".
- **Duplicate content across notes**: Split concept vs module. Module note documents what the code IS; concept note documents what a technique MEANS. Cross-link them.
