---
description: Throwaway shell scripts declare their tools with a nix-shell shebang
condition: '^#!\s*/(?:usr/)?bin/(?:env\s+)?(?:ba|z)?sh\b[^\n]*\n'
scope:
  - 'tool:write(**/.agents/scripts/**)'
  - 'tool:write(/tmp/**)'
interruptMode: always
---

Declare the tools a throwaway shell script needs with a nix-shell shebang
instead of assuming they are installed:

```bash
#!/usr/bin/env nix-shell
#! nix-shell -i bash -p jq ripgrep
```

For Python scripts, use a uv script with inline dependencies
(`#!/usr/bin/env -S uv run --script` and `# /// script` metadata).
