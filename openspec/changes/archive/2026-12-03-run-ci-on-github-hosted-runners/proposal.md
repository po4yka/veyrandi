## Why

The repository becomes public. The earlier runner on the owner's Mac must not serve a public repository, because every job runs repository code as a local user. GitHub-hosted runners are free for a public repository and give each job a new empty machine.

## What Changes

- Every job in `.github/workflows/` runs on a GitHub-hosted label: `xcode-27` for the Apple jobs and `ubuntu-latest` for the Security jobs.
- The workflows select Xcode 27.2 by path and fail with a clear message when the runner image lacks it.
- The shared-host job coordination (`tools/ci-host/`) and the use of `build-gate` in workflows are removed. `build-gate` stays as the owner's local build slot.
- The nightly matrix stays complete. Groups of native lanes run in parallel and share a build within each runner. `prepare` publishes the compiled discovery as an artifact, each lane publishes its result receipt as an artifact, and `finalize` verifies the exact union from those artifacts.
- Portable checks, Release, and platform analysis use independent jobs. Proposal-only changes use a scoped check. Successful producer evidence supports a partial rerun.
- The nightly semantic analysis covers all files each night, because a hosted runner keeps nothing between runs.
- The disabled review workflows `claude-review.yml` and `codex-review.yml` are removed, with their variables.
- Job limits are 350 minutes or less.
- OpenSpec changes that describe the earlier CI are deleted.

## Impact

- Specs: `development-workflow` and `test-validation`.
- Code: `.github/`, `tools/ci-ios.py` and its tests, `tools/tests/`, `docs/ci.md` and related documents.
- Breaking: the commands `prepare` and `finalize` of `tools/ci-ios.py` get the options `--plan-from` and `--inputs`; no earlier workflow remains.
