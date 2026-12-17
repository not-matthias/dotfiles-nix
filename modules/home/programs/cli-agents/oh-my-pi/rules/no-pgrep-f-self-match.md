---
description: "Never use `pgrep -f` or `pkill -f`: they match the shell or ssh command line that runs them"
condition: "\\b(?:pgrep|pkill)\\b[^|;&\\n]*\\s(?:-[a-zA-Z]*f|--full\\b)"
scope: "tool:bash"
interruptMode: always
---

<!-- Source: https://github.com/GuillaumeLagrange/dotfiles/commit/8261afc47616e81de33d9c1ac4ff0d0b94ec72ff -->

`pgrep -f` and `pkill -f` match full command lines. That includes the `bash -c` or ssh remote command that runs them, because the pattern appears in it. A `while pgrep -f ...; do sleep 5; done` wait finds itself and never exits, and `pkill -f <pattern>` can kill the shell that runs it.

Use one of these instead:
- Record the PID when you launch the process (`setsid nohup cmd > job.log 2>&1 < /dev/null & echo $! > job.pid`), then wait with `pidwait -F job.pid` or `while kill -0 "$(cat job.pid)" 2>/dev/null; do sleep 5; done`.
- Match the exact process name with `pgrep -x <comm>` or `pkill -x <comm>`.
- Wait for a completion marker the job writes, such as `until grep -q DONE job.log; do sleep 5; done`, and also check for a failure marker.

If you really need `-f`, make sure the pattern cannot appear in your own command line, for example with the `[i]nstall.sh` bracket trick.
