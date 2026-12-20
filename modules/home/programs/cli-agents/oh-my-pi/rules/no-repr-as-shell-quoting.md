---
description: "Python repr() is not shell quoting"
condition: '\b(?:sh|os\.system|subprocess\.\w+)\(\s*f["''][^\n]*?\{[^{}\n]*!r\}'
scope:
  - 'tool:eval'
  - 'tool:bash'
interruptMode: always
---

Do not quote shell arguments with `!r` or `repr()`. A Python string literal is not a shell word: newlines become a literal `\n` inside single quotes, so Markdown posted to Linear or GitHub shows `\n\n` instead of line breaks, and an apostrophe breaks the quoting.

Pass text through a file or stdin instead:
- `write(path, body)`, then `linear issue comment add COD-123 --body-file path` (or `linear api ... --variable body=@path`, `gh ... --body-file path`).
- In bash, use a quoted heredoc: `linear issue comment add COD-123 --body-file - <<'EOF'`.
- For a short single-line argument, use `shlex.quote(value)`.

After posting, read the result back (`linear issue comment list`) and check the rendered text.
