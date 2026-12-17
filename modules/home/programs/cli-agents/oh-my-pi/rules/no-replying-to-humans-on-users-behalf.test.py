#!/usr/bin/env -S uv run --script
# /// script
# requires-python = ">=3.11"
# ///
"""Exercise rule boundaries via OMP's native matcher."""

import json
import subprocess
import sys
from pathlib import Path

RULE = Path(__file__).with_name("no-replying-to-humans-on-users-behalf.md")
NAME = RULE.stem

# (name, expected trigger, source, tool, path, content)
CASES = [
    ('thread_reply', True, 'tool', 'bash', None, 'gh api repos/a/b/pulls/1/comments/2/replies -f body=done'),
    ('resolve', True, 'tool', 'bash', None, 'gh api graphql -f query=\'mutation { resolveReviewThread(input:{threadId:"x"}) { thread { id } } }\''),
    ('pr_comment', True, 'tool', 'bash', None, "gh pr comment 12 --body 'fixed'"),
    ('issue_comment', True, 'tool', 'bash', None, 'gh issue comment 3 -b hi'),
    ('pr_review', True, 'tool', 'bash', None, 'gh pr review 12 --approve'),
    ('close_comment', True, 'tool', 'bash', None, "gh pr close 12 --comment 'superseded'"),
    ('pr_view', False, 'tool', 'bash', None, 'gh pr view 12 --comments'),
    ('list_threads', False, 'tool', 'bash', None, "gh api graphql -f query='{ repository { pullRequest(number:1) { reviewThreads { nodes { isResolved } } } } }'"),
    ('close_plain', False, 'tool', 'bash', None, 'gh pr close 12'),
    ('skill_doc_edit', False, 'tool', 'edit', 'SKILL.md', 'Use gh pr comment to reply.'),
    ('prose', False, 'text', None, None, 'I will not run gh pr comment.'),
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
