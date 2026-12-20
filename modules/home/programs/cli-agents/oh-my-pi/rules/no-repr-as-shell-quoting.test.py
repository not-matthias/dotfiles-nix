#!/usr/bin/env -S uv run --script
# /// script
# requires-python = ">=3.11"
# ///
"""Exercise repr-as-shell-quoting detection through omp's native matcher."""

import json
import subprocess
import sys
from pathlib import Path

RULE = Path(__file__).with_name("no-repr-as-shell-quoting.md")
NAME = RULE.stem

REPORTED = (
    'body = """@adrien ready for review.\n\nTwo decisions to validate:"""\n'
    "print(sh(f\"linear api {'mutation($body:String!){ commentCreate(input:{issueId:\\\"COD-4467\\\", body:$body}){ success } }'!r} --variable body={body!r}\"))"
)

CASES = [
    ("reported_eval", True, "tool", "eval", REPORTED),
    ("subprocess_shell", True, "tool", "eval", "subprocess.run(f\"gh pr comment 1 --body {text!r}\", shell=True)"),
    ("bash_python_c", True, "tool", "bash", "python3 -c 'import os; os.system(f\"echo {msg!r}\")'"),
    ("print_repr", False, "tool", "eval", 'print(f"value={body!r}")'),
    ("body_file", False, "tool", "eval", 'write("/tmp/c.md", body)\nsh("linear issue comment add COD-1 --body-file /tmp/c.md")'),
    ("shlex_quote", False, "tool", "eval", 'sh(f"echo {shlex.quote(msg)}")'),
    ("wrong_surface", False, "text", None, 'Never write sh(f"echo {x!r}") for shell quoting.'),
]


def run_case(case, isolated: bool) -> bool:
    name, expected, source, tool, content = case
    command = ["omp", "ttsr", "test", "--json", "--file", "-", "--source", source]
    if isolated:
        command.extend(["--rule", str(RULE)])
    if tool:
        command.extend(["--tool", tool])
    result = subprocess.run(command, input=content, capture_output=True, text=True, check=True)
    triggered = json.loads(result.stdout).get("triggered", [])
    hit = next((rule for rule in triggered if rule.get("name") == NAME), None)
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
