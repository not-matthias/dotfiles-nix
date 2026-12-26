---
name: docs-rs
description: "Use when looking up Rust crate documentation or APIs on docs.rs or crates.io: finding crates, item signatures and docs, or the methods, fields, and variants of a type or trait."
---

# docs.rs lookup

Script in this skill's directory. Runs with `bun`, no install. Prints Markdown.

```bash
S=<skill-dir>/scripts/docs-rs.ts
bun $S search <query> [limit]            # crates.io search, limit ≤ 30 (default 10)
bun $S overview <crate> [version]        # metadata, crate docs, top-level items
bun $S item <crate> <path> [version]     # signature, docs, members of one item
bun $S members <crate> <path> [version]  # all methods/fields/variants with full signatures
```

- `version`: default `latest`. Take it from `Cargo.lock` when it matters.
- `path`: defining module path, crate prefix optional. Re-export paths may miss: `tokio sync::Mutex` suggests `tokio::sync::mutex::Mutex`. Retry with the suggestion.
- `item` and `members` need rustdoc JSON. Older releases lack it and fail. Retry with `latest` or open `https://docs.rs/<crate>/<version>/`.
- Which trait provides a method (e.g. `Itertools`, `StreamExt`): use `members`.
- Exit codes: 2 usage error, 1 network or docs error.
