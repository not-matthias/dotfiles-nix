# Landing: moved bases, batches, stacks

## The base moved

1. Check that a rebase is needed: `git rev-list --count <head>..origin/<base>` is above 0.
2. Rebasing a pushed branch needs `force-push`. Not allowed: ask, or replay the commits onto the base in a clean worktree and land that as `push-main`. A replayed PR does not close itself; closing it is a separate step without a comment.
3. Keep the old head in a backup ref. Push with `--force-with-lease`, never plain `--force`.
4. Prove the content is unchanged: `git range-diff <old base>..<old head> <new base>..<new head>`. Every line `=` keeps the review valid; anything else goes back to the reviewer. The required checks run again in both cases.
5. Signatures required: every commit shows `G` in `git log --format='%h %G? %s'`.
6. Compare the check names with those on the old head. Some review bots run only when a PR opens, so their check never appears on the new commit. After about 5 minutes stop waiting. Triggering the bot needs a public comment: ask, unless the policy allows it.

## Several PRs as one batch

Worth it when the full checks are slow. Otherwise land one at a time.

1. Only reviewed PRs join. Fix the order and the base, then allow no other landing on the base until the push.
2. Rehearse early with the members that are ready. If one turns red, compare the stack with and without it.
3. Give a late member a cut-off time. If it misses, it goes into the next batch.
4. Assign shared numbers once, after the final rebase. Two branches with the same number merge without a conflict.
5. Run the full checks once on the final commit. Compare each PR's patch in the batch with the reviewed one; explain every difference.
6. Something "harmless" that wants to land in between: compare the file lists yourself first.

## Stacked PRs

- Review and check each layer at its own tip, against its parent. Land from the bottom up.
- A PR merged into its parent branch shows as merged but is not on the default branch. Verify there.
- Restack each child from its old parent tip, one layer at a time. Recipes: skill://git-delivery, section on stacked PRs.

## Red checks

- "Already broken before" needs proof: the same command fails with the same cause on the base commit.
- A timeout is not a verdict. Get a real result before you land.
- A changed snapshot is not accepted because it looks plausible. Find the commit that changed it and confirm that the new output is right.
- Killed by signal 9 or 15 usually means out of memory: run it again with fewer jobs before you debug the code.
