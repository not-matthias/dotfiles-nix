#!/usr/bin/env -S uv run --script
# /// script
# requires-python = ">=3.11"
# ///
"""Exercise rule boundaries via OMP's native matcher."""

import json
import subprocess
import sys
from pathlib import Path

RULE = Path(__file__).with_name("no-sleep-poll.md")
NAME = RULE.stem

# (name, expected trigger, source, tool, path, content)
CASES = [
    ('sleep_tail', True, 'tool', 'bash', None, 'sleep 30; tail -20 build.log'),
    ('sleep_and_gh', True, 'tool', 'bash', None, 'sleep 60 && gh run view 123'),
    ('sleep_suffix_cat', True, 'tool', 'bash', None, 'sleep 2m; cat out.txt'),
    ('sleep_pgrep', True, 'tool', 'bash', None, 'sleep 5 && pgrep -x cargo'),
    ('until_loop', False, 'tool', 'bash', None, 'until grep -q DONE log; do sleep 5; done'),
    ('kill_loop', False, 'tool', 'bash', None, 'while kill -0 "$pid"; do sleep 5; done; tail log'),
    ('sleep_then_build', False, 'tool', 'bash', None, 'sleep 1; cargo build'),
    ('lone_sleep', False, 'tool', 'bash', None, 'sleep 10'),
    ('edit', False, 'tool', 'edit', 'run.sh', 'sleep 30; tail -20 build.log'),
    ('prose', False, 'text', None, None, 'sleep 30; tail log'),
]


def run_case(case: tuple, isolated: bool) -> bool:
    name, expected, source, tool, path, content = case
    command = ["omp", "ttsr", "test", "--json", "--file", "-", "--source", source]
    if isolated:
        command.extend(["--rule", str(RULE)])
    if tool:
        command.extend(["--tool", tool])
    if path:
        command.extend(["--path", path])
    result = subprocess.run(command, input=content, capture_output=True, text=True, check=True)
    hits = json.loads(result.stdout).get("triggered", [])
    hit = next((item for item in hits if item.get("name") == NAME), None)
    correct = (hit is not None) == expected
    if hit is not None:
        correct = correct and bool(hit.get("matched", {}).get("regex"))
    mode = "isolated" if isolated else "discovery"
    print(f"[{mode}] {'ok' if correct else 'FAIL'} {name}: triggered={hit is not None}, expected={expected}")
    return correct


def main() -> int:
    listing = subprocess.run(["omp", "ttsr", "list", "--json"], capture_output=True, text=True, check=True)
    modes = [True]
    if NAME in listing.stdout:
        modes.append(False)
    else:
        print(f"[discovery] skipped: {NAME} not installed yet (Home Manager activation pending)")
    failures = sum(not run_case(case, isolated) for isolated in modes for case in CASES)
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
