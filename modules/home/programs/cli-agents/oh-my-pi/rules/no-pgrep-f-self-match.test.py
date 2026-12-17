#!/usr/bin/env -S uv run --script
# /// script
# requires-python = ">=3.11"
# ///
"""Exercise rule boundaries via OMP's native matcher."""

import json
import subprocess
import sys
from pathlib import Path

RULE = Path(__file__).with_name("no-pgrep-f-self-match.md")
NAME = RULE.stem

# (name, expected trigger, source, tool, path, content)
CASES = [
    ('pgrep_f', True, 'tool', 'bash', None, "while pgrep -f 'cargo build'; do sleep 5; done"),
    ('pgrep_af', True, 'tool', 'bash', None, 'pgrep -af install.sh'),
    ('pkill_f', True, 'tool', 'bash', None, 'pkill -f vite'),
    ('pgrep_full', True, 'tool', 'bash', None, 'pgrep --full node'),
    ('pgrep_x', False, 'tool', 'bash', None, 'pgrep -x cargo'),
    ('pkill_x', False, 'tool', 'bash', None, 'pkill -x vite'),
    ('pipe_grep_f', False, 'tool', 'bash', None, 'pgrep cargo | grep -f patterns.txt'),
    ('edit', False, 'tool', 'edit', 'run.sh', 'pgrep -f install.sh'),
    ('prose', False, 'text', None, None, 'pgrep -f matches itself'),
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
