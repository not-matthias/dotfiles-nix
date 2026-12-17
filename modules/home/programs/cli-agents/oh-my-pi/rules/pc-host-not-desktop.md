---
description: The fw-desktop machine is the pc host; do not build the desktop host by mistake
condition: '(?:\.#|nixosConfigurations\.|-H\s+)desktop(?![\w-])'
scope:
  - 'tool:bash'
interruptMode: always
---

In dotfiles-nix, `fw-desktop` is the `pc` host: use `.#pc` and `hosts/pc/`.
`desktop` is a different machine, and building it here can fail. Target it
only if the user named the `desktop` host explicitly.
