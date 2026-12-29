cd "${MANAGED_SKILLS_DIR:-$HOME/.omp/agent/managed-skills}"

fail() {
  echo "managed-skills-sync: $1" >&2
  notify-send -u critical "Managed skills not synced" "$1" || true
  exit 1
}

# Nobody can answer a pinentry prompt here, so sync commits are unsigned.
git() {
  command git \
    -c commit.gpgsign=false \
    -c credential.https://github.com.helper= \
    -c credential.https://github.com.helper='!gh auth git-credential' \
    "$@"
}

[ "$(git symbolic-ref --quiet --short HEAD)" = main ] || fail "The checkout is not on main."
[ ! -e "$(git rev-parse --git-path MERGE_HEAD)" ] || fail "A merge is already in progress."

git add -A
if ! git diff --cached --quiet; then
  secret_pattern='\bgh[pousr]_[A-Za-z0-9]{30,}|github_pat_\w{30,}|(?<![A-Za-z])sk-[A-Za-z0-9_-]{24,}|\bAKIA[A-Z0-9]{16}|\bxox[abp]-[\w-]{20,}|-----BEGIN [A-Z ]*PRIVATE KEY|lin_api_\w{20,}|pylf_\w{20,}|\beyJ[\w-]{20,}\.[\w-]{20,}'
  # Count instead of grep -q: an early exit breaks the pipe, and pipefail would hide the match.
  leaks=$(git diff --cached --no-ext-diff --no-color -U0 | grep -acP "^\+.*(?:$secret_pattern)" || true)
  if [ "$leaks" != 0 ]; then
    git reset -q
    fail "A changed skill contains something that looks like a secret."
  fi
  git commit -q -m "chore(skills): sync from $(uname -n)"
fi

git fetch -q origin main
if ! git merge-base --is-ancestor origin/main HEAD; then
  # Test the merge in memory, so a conflict never leaves markers in live skills.
  git merge-tree --write-tree HEAD origin/main >/dev/null ||
    fail "Local and remote skills conflict. Merge origin/main by hand."
  git merge -q --no-edit origin/main
fi

if [ "$(git rev-parse HEAD)" != "$(git rev-parse origin/main)" ]; then
  git push -q origin HEAD:main
fi
