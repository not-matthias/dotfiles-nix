---
description: Do not add module-level Rust consts that only one function uses
condition: '(?m)^\+?(?:pub\((?:crate|super|self)\)\s+)?const\s+[A-Z][A-Z0-9_]*\s*:'
scope:
  - 'tool:edit(*.rs)'
  - 'tool:write(*.rs)'
interruptMode: always
---

Do not add a module-level `const` that only one function uses. Check its
users first. If there is only one:

- Declare it inside that function, at the top of the body. It keeps the name
  and stays next to the only code that reads it.
- Or use the literal directly when the name adds nothing (`0`, `1`, an obvious
  buffer size used once).

Keep a module-level `const` only when two or more functions use it, it is part
of the public API, or it is a tuning knob a reader must find without opening a
function.
