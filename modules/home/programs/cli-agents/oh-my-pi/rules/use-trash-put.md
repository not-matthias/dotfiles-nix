---
description: "Use trash-put instead of permanently deleting files with rm"
condition:
  - '(?:^|(?:&&|\|\||[;&|])|\r?\n)\s*(?:[A-Za-z_][A-Za-z0-9_]*=[^\s;&|]+\s+)*(?:(?:sudo|env)(?:\s+(?:-[^\s;&|]+(?:\s+[^\s;&|]+)?|[A-Za-z_][A-Za-z0-9_]*=[^\s;&|]+))*\s+)?rm(?=\s|$)'
  - '\bfind\b[^;&|\n]*\s-(?:delete\b|exec(?:dir)?\s+rm(?=\s))'
  - '\bxargs\b[^;&|\n]*?\s(?:sudo\s+)?rm(?=\s|$)'
  - '\b(?:fd|fdfind)\b[^;&|\n]*\s(?:-x|-X|--exec|--exec-batch)\s+rm(?=\s|$)'
scope: "tool:bash"
interruptMode: always
---

Use `trash-put` instead of directly running `rm` so deleted files can be restored from the trash. Replace direct `rm <path>` with `trash-put <path>`, including command chains and `sudo` or `env` prefixes. The same applies to bulk deletes: use `find … -exec trash-put {} +`, `xargs trash-put`, or `fd … -X trash-put` instead of `find -delete`, `xargs rm`, or `fd -x rm`. This does not apply to `git rm` or `docker --rm`.
