## Why

On 2026-12-09, `main` became red five times in one day, and each time a later pull request repaired it. No check was required before a merge, each merge cancelled the `main` run of the merge before it, bot pull requests ran no repository check, and no pull request check compiled the iOS app.

## What Changes

- One job, `Merge gate`, gives one result for each pull request and each push to `main`. It runs with `always()` and passes only when each selected check passed. The owner makes it the one required status check of the ruleset.
- Dependabot and Renovate pull requests run the same checks as a maintainer pull request, the Apple jobs included. Same-repository draft pull requests use the same checks as ready pull requests. A fork pull request runs no Apple CI, and its gate fails with a message.
- Each push to `main` has its own concurrency group, so the next merge does not cancel it. A pull request groups by its number.
- A pull request or a push to `main` that changes an input of the iOS app compiles it with `./tools/build.sh` in a separate job.

## Impact

- Specs: `development-workflow` (validation selection, hosted runners, the merge gate, the iOS compile).
- Code: `.github/workflows/ci.yml`, `tools/ci-source.py` and its tests, `tools/tests/test_repository_rules.py`, `tools/tests/test_ci_ios.py`, `docs/ci.md`, `docs/rules.md`.
- The ruleset is a repository setting. The owner applies it after the merge; the workflow is correct before and after.
