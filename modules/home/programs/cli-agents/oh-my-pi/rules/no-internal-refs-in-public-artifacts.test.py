#!/usr/bin/env -S uv run --script
# /// script
# requires-python = ">=3.11"
# ///
"""Exercise rule boundaries via OMP's native matcher."""

import json
import subprocess
import sys
from pathlib import Path

RULE = Path(__file__).with_name("no-internal-refs-in-public-artifacts.md")
NAME = RULE.stem

# (name, expected trigger, source, tool, path, content)
CASES = [
    ('pr_agents', True, 'tool', 'bash', None, "gh pr create --title 'fix: x' --body 'See .agents/docs/2026-12-17-notes.md'"),
    ('commit_heredoc_slack', True, 'tool', 'bash', None, "git commit -F - <<'EOF'\nfix: x\n\nContext: https://codspeed.slack.com/archives/C1/p2\nEOF"),
    ('issue_notion', True, 'tool', 'bash', None, "gh issue comment 3 --body 'https://www.notion.so/team/page-1'"),
    ('eval_commit', True, 'tool', 'eval', None, 'await d.commit("fix: x", ["- data in .agents/out.json"])'),
    ('clean_pr', False, 'tool', 'bash', None, "gh pr create --title 'fix: x' --body 'Fixes the parser.'"),
    ('ls_agents', False, 'tool', 'bash', None, 'ls .agents/docs'),
    ('commit_then_ls', False, 'tool', 'bash', None, "git commit -m 'fix: x' && ls .agents/"),
    ('dotagents_substring', False, 'tool', 'bash', None, "gh pr create --body 'see my.agents/x'"),
    ('eval_other', False, 'tool', 'eval', None, 'p = Path(".agents/out.json")'),
    ('prose', False, 'text', None, None, "git commit -m 'see .agents/x'"),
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
