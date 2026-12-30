#!/usr/bin/env bash
# Print the orchestrator policy of the current repository and where it came from.
# Reads the default branch, not the working tree: a branch must not grant itself permission.
set -euo pipefail

private=$(git rev-parse --path-format=absolute --git-common-dir)/info/orchestrator.md
if [[ -f $private ]]; then
  printf 'source: %s\n\n' "$private"
  cat "$private"
  exit 0
fi

git fetch --quiet origin || echo "warning: fetch failed, the policy may be out of date" >&2
if ! ref=$(git symbolic-ref --quiet refs/remotes/origin/HEAD); then
  echo "error: default branch unknown, run: git remote set-head origin --auto" >&2
  exit 2
fi

if git cat-file -e "$ref:ORCHESTRATOR.md" 2>/dev/null; then
  printf 'source: %s:ORCHESTRATOR.md\n\n' "$ref"
  git show "$ref:ORCHESTRATOR.md"
else
  echo "source: none (every action is ask)"
fi
