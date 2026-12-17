---
description: Do not reference gitignored .agents files in source code comments
condition: '(?m)(?://|#|/\*|^\s*\*|--)[^\n]*(?<![\w.-])\.agents/'
scope:
  - 'tool:edit(*.{rs,ts,tsx,js,jsx,mjs,cjs,py,go,c,h,cc,cpp,hpp,java,kt,zig,nix,lua,luau})'
  - 'tool:write(*.{rs,ts,tsx,js,jsx,mjs,cjs,py,go,c,h,cc,cpp,hpp,java,kt,zig,nix,lua,luau})'
interruptMode: always
---

Do not reference `.agents/` files in source comments. The directory is gitignored
scratch space, so other readers cannot follow the reference. State the relevant
fact in the comment itself, or leave it out.
