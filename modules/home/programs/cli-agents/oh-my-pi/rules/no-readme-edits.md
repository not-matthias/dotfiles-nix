---
description: Do not modify a README unless the user asked for that README change
condition: '^'
scope:
  - 'tool:edit(**/README*)'
  - 'tool:write(**/README*)'
  - 'tool:edit(**/readme*)'
  - 'tool:write(**/readme*)'
interruptMode: always
---

Do not modify a README unless the user explicitly asked for that README change.
If the change looks needed, propose it in chat and let the user decide.
