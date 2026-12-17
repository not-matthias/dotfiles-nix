#!/usr/bin/env -S uv run --script
# /// script
# requires-python = ">=3.11"
# ///
"""Exercise rule boundaries via OMP's native matcher."""

import json
import subprocess
import sys
from pathlib import Path

RULE = Path(__file__).with_name("managed-skill-delete-check-contents.md")
NAME = RULE.stem

# (name, expected trigger, source, tool, path, content)
CASES = [
    ('delete', True, 'tool', 'manage_skill', None, '{"action":"delete","name":"foo"}'),
    ('delete_spaced', True, 'tool', 'manage_skill', None, '{"action": "delete", "name": "foo"}'),
    ('update', False, 'tool', 'manage_skill', None, '{"action":"update","name":"foo","body":"delete old steps"}'),
    ('create', False, 'tool', 'manage_skill', None, '{"action":"create","name":"foo"}'),
    ('bash_json', False, 'tool', 'bash', None, 'echo \'{"action":"delete"}\''),
    ('prose', False, 'text', None, None, '"action": "delete" removes the skill'),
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
