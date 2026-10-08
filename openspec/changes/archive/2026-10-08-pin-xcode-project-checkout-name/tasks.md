# Tasks

## 1. Checkout-independent project check

- [x] 1.1 Add `tools/tests/test_verify_project.py`: a copy of the checkout in a directory named `some-worktree` passes the check, a stale project fails and names the write command, `--write` restores the tracked project from any directory name, and an unknown argument fails with a usage message and writes nothing. Observe 4 failures with the tool at HEAD.
- [x] 1.2 Generate under the fixed name `veyrandi` and add `--write` in `tools/verify-project.py`. Observe the 4 tests green and `python3 tools/verify-project.py` pass in this worktree.
- [x] 1.3 Regenerate the tracked project under `veyrandi` and confirm that only the local package folder reference changes and the shared scheme does not.

## 2. Documentation

- [x] 2.1 Name the write command in `README.md`, `docs/dependency-security.md` and the `ios-build-test` skill, update the skill hashes in `skills-lock.json`, and verify with `python3 tools/verify-skills.py`.

## 3. Verification

- [x] 3.1 `./tools/check.sh` passes in this worktree.
- [x] 3.2 `./tools/build.sh` builds the app for the Simulator from the regenerated project.
- [x] 3.3 `./tools/openspec.sh validate pin-xcode-project-checkout-name --strict --no-interactive` passes.
