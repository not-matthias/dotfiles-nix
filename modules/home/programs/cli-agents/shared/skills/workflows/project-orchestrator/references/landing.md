# Landing: moved bases, batches, stacks

## The base moved

1. Rebase only if `git rev-list --count <head>..origin/<base>` is above 0.
2. Rebasing a pushed branch needs `force-push`. Not allowed: ask, or replay the commits onto the base in a clean worktree and land them as `push-main`. A replayed PR does not close itself: close it separately, without a comment.
3. Keep the old head in a backup ref. Push with `--force-with-lease`, never plain `--force`.
4. Prove the content is unchanged: `git range-diff <old base>..<old head> <new base>..<new head>`. Every line `=` keeps the review valid; anything else goes back to the reviewer. Required checks run again in both cases.
5. Signatures required: every commit shows `G` in `git log --format='%h %G? %s'`.
6. Compare check names with the old head. Some review bots run only when a PR opens, so their check never appears: stop waiting after about 5 minutes. Triggering the bot needs a public comment: ask, unless the policy allows it.

## Several PRs as one batch

Only when the full checks are slow. Otherwise land one at a time.

1. Only reviewed PRs join. Fix order and base; nothing else lands on the base until the push.
2. Rehearse early with the ready members. Red: compare the stack with and without each one.
3. Late members get a cut-off time, then wait for the next batch.
4. Assign shared numbers once, after the final rebase. Two branches with the same number merge without a conflict.
5. Run the full checks once on the final commit. Compare each PR's patch with the reviewed one; explain every difference.
6. Something "harmless" wants to land in between: compare the file lists yourself first.

## Stacked PRs

- Review and check each layer at its own tip, against its parent. Land from the bottom up.
- A PR merged into its parent branch shows as merged but is not on the default branch. Verify there.
- Restack each child from its old parent tip, one layer at a time: skill://git-delivery, section on stacked PRs.

## Red checks

- "Already broken before" needs proof: same command, same cause on the base commit.
- A timeout is not a verdict. Get a real result before you land.
- Changed snapshot: find the commit that changed it and confirm that the new output is right.
- Killed by signal 9 or 15: usually out of memory. Run again with fewer jobs before you debug the code.
