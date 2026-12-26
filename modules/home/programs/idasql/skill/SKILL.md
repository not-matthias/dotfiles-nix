---
name: idasql
description: Use when analyzing binaries or IDA databases with the IDASQL CLI or live IDA SQL interface, including functions, strings, cross-references, types, decompilation, annotations, HTTP, or MCP.
---

# IDASQL

Use for structured access to a binary or IDA database. Keep execution boundary explicit:

```text
agent -> idasql -> IDALib -> raw binary or IDB
```

Agent issues SQL, interprets results. IDASQL runs IDA analysis in background; do not invent an export or indexing step.

## Start a session

```bash
idasql -s <binary-or-idb> -q 'SELECT * FROM binary;'
```

- `-s`: raw binary (triggers fresh IDA analysis) or existing `.idb` / `.i64`.
- `-i`: REPL. `-f analysis.sql`: SQL file. `--http <port>` / `--mcp <port>`: long-lived server.
- Opening and analyzing a database is the expensive part: keep one session open for multi-step work, preferably one long-lived server; do not restart IDASQL per query.

Orient first with the binary table:

```sql
SELECT * FROM binary;
```

Discover exact columns at runtime; do not guess from a remembered schema:

```sql
PRAGMA table_xinfo(funcs);
PRAGMA table_xinfo(strings);
PRAGMA table_xinfo(xrefs);
```

## Query safely

Keep exploratory queries narrow and bounded:

```sql
SELECT addr, name, size FROM funcs ORDER BY size DESC LIMIT 20;
SELECT addr, content FROM strings WHERE content LIKE '%error%' LIMIT 50;
SELECT * FROM xrefs WHERE to_addr = 0x401000 LIMIT 50;
```

- Adjust column names to the current database's schema output.
- Once table shape known, prefer explicit columns and `LIMIT` over `SELECT *`.
- Join related tables only after checking their schemas.

## Read before write

Database is mutable state:

1. Read the relevant function, type, or annotation.
2. Confirm target address and current value.
3. Make the smallest supported update.
4. Re-query target to verify.

`--write` (or `-w`) required for changes to persist on exit. Without it, read-only analysis only; do not assume edits survive. Be especially careful with comments, prototypes, applied types, decompiler annotations.

## HTTP and MCP

Repeated queries: start a local HTTP server:

```bash
idasql -s sample.i64 --http 8080
curl -X POST http://127.0.0.1:8080/query \
  -d "SELECT addr, name FROM funcs LIMIT 10"
```

- Use `--bind 127.0.0.1` unless remote access explicitly required.
- MCP: start with `--mcp`; read selected port from process output; connect agent to that endpoint.
- Interactive IDA session: `.http start` exposes the live GUI database without opening a second database.

## Troubleshooting

- Legacy 32-bit `.idb` may be upgraded to a sibling `.i64`. If IDASQL reports `reopen_with`, repeat the command with that path; do not query the empty upgrade session.
- Command fails: run `idasql --help`; use the installed binary's options, do not assume flags from another IDA release.

## Sources

- <https://github.com/allthingsida/idasql>
- <https://github.com/allthingsida/idasql-skills/blob/main/plugins/idasql/skills/connect/references/cli-reference.md>
- <https://github.com/allthingsida/idasql-skills/blob/main/plugins/idasql/skills/connect/references/schema-catalog.md>

<!-- Adapted as an original cross-agent guide from the upstream IDASQL documentation and schema references. -->
