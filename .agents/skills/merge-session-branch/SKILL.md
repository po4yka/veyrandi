---
name: merge-session-branch
description: Merge the claude/<name> branch of a finished child session into main, check the merged result, push the batch once, and remove the merged worktree and branch. Use when a parent session integrates the work of the sessions it started, or when asked to merge, land, or clean up a session branch or worktree.
license: PolyForm-Noncommercial-1.0.0
---

# Merge a session branch

A parent session merges each finished child branch into `main` in the main
checkout, checks the merged tree, pushes the batch once, and then removes what
it merged. [AGENTS.md](../../../AGENTS.md#work-and-authority) owns the Git
authority, the message format, and publication;
[agent-workflow](../../../docs/agent-workflow.md#concurrent-sessions-and-disk-space)
owns shared checkouts and cleanup. Do the steps in order for each branch.

## Steps

1. **Name the branch.** Use its full ref, `refs/heads/claude/<name>`, because a
   tag of the same name wins over a short name. The session note or
   `git worktree list` gives the branch and the worktree path. Done when the
   session reports that it ended or committed its work, `git log --oneline
   main..refs/heads/claude/<name>` shows those commits, and `git status --short`
   in its worktree is empty. Uncommitted files there are not on the branch: ask
   that session to commit them, or leave the branch for later.
2. **Prepare the main checkout.** Work in the main checkout on `main`; other
   sessions can have uncommitted files there. Keep those files as they are:
   they belong to other sessions. When `git merge` refuses because the merge
   touches one of them, wait for its session to commit, or ask the owner.
   Bring `main` level with `origin/main` first (`git fetch origin`, then
   `git merge --ff-only origin/main` when `main` is behind).
3. **Merge.** Read the branch commits and write the purpose of the batch as a
   Conventional Commit subject:

   ```sh
   git merge --no-ff -m "<type>(<scope>): <purpose>" refs/heads/claude/<name>
   ```

   For a conflict, read the commits of both sides for each file
   (`git log --oneline main...refs/heads/claude/<name> -- <file>`) and write a
   result that keeps both intents. Regenerate generated files instead of
   editing their conflict markers: `Veyrandi.xcodeproj` with step 4, and the
   hashes of `skills-lock.json` from the merged skill folders, then
   `python3 tools/verify-skills.py`. Done when `git diff --check` is clean and
   the merge commit exists.
4. **Regenerate the project.** When the merge changed `project.yml` or added,
   moved, or removed source files, run `python3 tools/verify-project.py --write`.
   It runs the XcodeGen version that `.mise.toml` pins and the checkout name
   that CI uses. Commit a changed `Veyrandi.xcodeproj` with a `build(project):`
   message.
5. **Lint.** When the merge changed Swift files, run `./tools/lint.sh`
   (`mise exec -- ./tools/lint.sh` when the shell does not use the pinned
   SwiftLint). Fix each error on `main` in a separate commit; a child branch can
   pass alone and fail after the merge.
6. **Check the merged behavior.** Select the checks from
   [Select local checks](../../../docs/testing.md#select-local-checks) for what
   the branch changed, and run native tests by class as
   [Run tests](../../../docs/testing.md#run-tests) shows. Run heavy commands in
   the machine build slot,
   [`build-gate -- <command>`](../../../docs/agent-workflow.md#shared-automation),
   when `command -v build-gate` finds it. Reuse a result of the child session
   only while its inputs are the same on the merged tree. A merge does not wait
   for CI or a full gate.
7. **Push once.** Merge every ready branch of the batch and finish its checks,
   then push `main` one time. When the push is rejected, fetch, merge
   `origin/main` with a Conventional message, and run again only the checks
   whose inputs changed.
8. **Remove the merged work.** After the push, and only for a session that
   ended, remove its worktree and branch. When `tools/clean-worktrees.py`
   exists, use it (read its `--help` first). Otherwise run
   `git worktree remove <path>` and `git branch -d claude/<name>`. When `git`
   refuses because the worktree has changes, read them with `git status` in it
   before you decide; `-d` refuses an unmerged branch, which means step 3 is
   not done.

## Report

Give each merged branch with its merge commit, each check with its command and
exit code, the pushed revision, and each worktree or branch that you kept and why.
