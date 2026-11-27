---
name: docs-rs
description: Use to look up Rust crate docs from crates.io/docs.rs: search crates, crate overview, item signatures and docs, trait/struct/enum members.
---

# docs.rs lookup

Use `scripts/docs-rs.ts` (run with `bun`; no install needed). It is in this skill's directory. Output is Markdown sent to stdout.

```bash
S=<skill-dir>/scripts/docs-rs.ts
bun $S search <query> [limit]            # crates.io search, limit ≤ 30 (default 10)
bun $S overview <crate> [version]        # metadata, crate docs, top-level items
bun $S item <crate> <path> [version]     # signature, docs, members of one item
bun $S members <crate> <path> [version]  # all methods/fields/variants with full signatures
```

- `version` defaults to `latest`. Use the crate's version from `Cargo.lock` when it matters.
- `path` matches the defining module path, with or without the crate prefix. Re-export paths may miss: `tokio sync::Mutex` suggests `tokio::sync::mutex::Mutex`. Retry with the suggestion.
- `item` and `members` need docs.rs rustdoc JSON, which only recent docs.rs builds have. Older releases fail with an error. Retry with `latest` or open `https://docs.rs/<crate>/<version>/`.
- Prefer `members` to find which trait provides a method (for example `Itertools`, `StreamExt`).
- Exit codes: 2 for a usage error, 1 for a network or docs error.
