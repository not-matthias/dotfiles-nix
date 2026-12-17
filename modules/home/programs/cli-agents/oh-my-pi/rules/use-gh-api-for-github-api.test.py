#!/usr/bin/env -S uv run --script
# /// script
# requires-python = ">=3.11"
# ///
"""Exercise rule boundaries via OMP's native matcher."""

import json
import subprocess
import sys
from pathlib import Path

RULE = Path(__file__).with_name("use-gh-api-for-github-api.md")
NAME = RULE.stem

# (name, expected trigger, source, tool, path, content)
CASES = [
    ('curl', True, 'tool', 'bash', None, 'curl -s https://api.github.com/repos/a/b/issues'),
    ('wget', True, 'tool', 'bash', None, 'wget -qO- https://api.github.com/repos/a/b'),
    ('chained', True, 'tool', 'bash', None, "cd x && curl -H 'Accept: application/json' https://api.github.com/user"),
    ('gh_api', False, 'tool', 'bash', None, 'gh api repos/a/b/issues'),
    ('raw', False, 'tool', 'bash', None, 'curl -sL https://raw.githubusercontent.com/a/b/main/x'),
    ('release_download', False, 'tool', 'bash', None, 'curl -LO https://github.com/a/b/releases/download/v1/x.tar.gz'),
    ('edit', False, 'tool', 'edit', 'x.sh', 'curl https://api.github.com/user'),
    ('prose', False, 'text', None, None, 'curl https://api.github.com/user'),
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
