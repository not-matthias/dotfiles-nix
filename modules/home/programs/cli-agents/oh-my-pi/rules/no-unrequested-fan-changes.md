---
description: "Change fw-fanctrl or other fan control only when the user asks for it"
condition:
  - '(?:^|&&|\|\||[;&]|\$\(|\r?\n|\\n|"command"\s*:\s*")\s*(?:(?:sudo|env|then|do|else)\s+|-\S+\s+|[A-Za-z_]\w*=\S+\s+|timeout\s+\S+\s+|ssh\s+(?:-\S+\s+)*[^\s-]\S*\s+\\?["'']?)*(?:[^\s;&|"'']*/)?(?:fw-fanctrl(?:\s+--?[\w-]+(?:[= ](?:JSON|NATURAL))?)*\s+(?:use|reset|reload|pause|resume)\b|ectool(?:\s+--?\S+)*\s+(?:fanduty|pwmsetfanrpm|autofanctrl)\b|systemctl(?:\s+--?\S+)*\s+(?:start|stop|restart|try-restart|reload|kill|enable|disable|mask|unmask)\s+(?:--?\S+\s+)*fw-fanctrl|pkill\s[^;&|\n]*fw-fanctrl)'
  - '\bfw-fanctrl(?:\.[\w-]+)*\s*=(?!=)|\b(?:defaultStrategy|strategyOnDischarging|speedCurve)\s*=(?!=)'
scope:
  - "tool:bash"
  - "tool:edit(*.nix)"
  - "tool:write(*.nix)"
interruptMode: always
---

Do not change fan control unless the user asked for that change: no `fw-fanctrl` strategy switch, no service restart, no `ectool` fan command, no edit of the fan config. High temperature or a slow build is not a request. Report it, suggest the command, and let the user decide.

Reading is fine: `fw-fanctrl print all`, `systemctl status fw-fanctrl`. If the user did ask for this change, continue with it and do only what was asked.
