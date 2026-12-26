---
name: samply-profiler
description: "Use when recording or analyzing CPU profiles with samply: profiling commands, Rust tests, or benchmarks, finding hot paths, reading Firefox Profiler JSON or profiler.firefox.com captures, or fixing perf_event_paranoid, mmap, JSLB, and symbolication failures."
license: MIT
---

<!--
Sources:
- https://agentskills.io/llms.txt
- https://agentskills.io/skill-creation/using-scripts.md
- https://github.com/firefox-devtools/profiler
- https://raw.githubusercontent.com/firefox-devtools/profiler/main/docs-developer/gecko-profile-format.md
- https://raw.githubusercontent.com/firefox-devtools/profiler/main/docs-developer/processed-profile-format.md
- https://raw.githubusercontent.com/firefox-devtools/profiler/main/docs-developer/CHANGELOG-formats.md
- https://github.com/mstange/json-slabs
- https://github.com/mstange/samply
-->

# Samply Profiling and Analysis

Capture reproducible CPU workloads with `samply`; inspect the resulting Firefox Profiler profile offline or in the Firefox Profiler UI. Bundled analyzer handles gzip-compressed or plain Firefox Profiler **JSON**, not binary JSLB.

## Route by task

- **Capture a command, service, Rust test, or benchmark; short-command and before/after recipes**: read [capture-workflows.md](references/capture-workflows.md).
- **Capture fails before target starts** (`Failed to start profiling: mmap failed`, `level needs to be set to 1 or lower`, `perf_event_paranoid`, `perf_event_mlock_kb`): read [linux-perf-access.md](references/linux-perf-access.md) — paranoid and mlock-quota fixes, kernel-matched perf without sudo.
- **`.jslb`/`.jslb.gz` file or format error** (`Could not parse the input file as JSON`, `LinuxPerf(UnrecognizedMagicValue)`): read [jslb-format.md](references/jslb-format.md) before renaming, importing, or converting the file — detection, `load` versus `import`, support probing.
- **Profile tables, stack walking, exact binary matching, or NixOS/offline symbolication**: read [firefox-profiler-format.md](references/firefox-profiler-format.md).
- **Offline thread, library, flat-hotspot, or call-tree analysis**: read [scripts.md](references/scripts.md); use existing `scripts/analyze_profile.py` entry point.

## Basic capture

Prefer an optimized, reproducible workload; keep debug symbols available. Check installed command's help for presymbolication spelling: use whichever is supported, `--unstable-presymbolicate` or `--presymbolicate`. Retain any sidecars.

```bash
samply record --save-only --unstable-presymbolicate \
  -o /tmp/profile.json.gz -- <command> <args>
```

Short command: repeat it rather than profiling shell-loop overhead:

```bash
samply record --save-only --unstable-presymbolicate \
  --iteration-count 30 -o /tmp/profile.json.gz -- <short-command> <args>
```

On Linux, attach to an existing process or capture the whole system only when needed:

```bash
samply record --save-only --unstable-presymbolicate \
  --duration 30 --pid <pid> -o /tmp/profile.json.gz
samply record --save-only --unstable-presymbolicate \
  --duration 30 --all -o /tmp/system-profile.json.gz
```

Separate debug symbols: `--symbol-dir <dir>`. Before/after captures: hold command, inputs, build mode, sampling settings, and machine conditions constant.

## Analyze JSON profiles offline

`scripts/analyze_profile.py` sits next to this `SKILL.md`. Set `SKILL_DIR` to the directory this file was loaded from; run the script with `--help` rather than reading its source:

```bash
SKILL_DIR=/path/to/samply-profiler
uv run python "$SKILL_DIR/scripts/analyze_profile.py" /tmp/profile.json.gz threads
uv run python "$SKILL_DIR/scripts/analyze_profile.py" /tmp/profile.json.gz libs
uv run python "$SKILL_DIR/scripts/analyze_profile.py" /tmp/profile.json.gz \
  flat --auto --resolve --binary ./target/release/my-binary --top 40
uv run python "$SKILL_DIR/scripts/analyze_profile.py" /tmp/profile.json.gz \
  tree --auto --resolve --binary ./target/release/my-binary --depth 12 --min-pct 1.0
```

- Input: `profile.json`, `profile.json.gz`, or JSON on stdin.
- Lists threads and libraries, ranks self-time and inclusive total-time, walks top-down stacks, resolves raw hexadecimal names through `addr2line`.
- Select the workload thread, not an idle, runtime, GC, or helper thread.
- Treat small sample-count differences as noise until repeated captures confirm them.

## Interpretation

- **Self time**: leaf work directly sampled on CPU. **Total time**: parents containing that work.
- Report hottest top-down chain before individual leaf functions.
- Separate allocator, formatting, decoding, synchronization, logging, and test-harness overhead from target workload.
- Symbols still raw: use the exact executable captured by samply, retain debug info, or pass `--binary` explicitly.
- Comparisons: report command, binary/build mode, selected thread and sample count, major self/total shifts, unresolved symbols.
