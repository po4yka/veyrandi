# Evidence

TDD applies at the public boundary of the tool: the command `python3 tools/verify-project.py [--write]` run in a copy of the checkout. Logs are in `.local-output/`.

## Cause

- Apple CI runs 37722496992 (b1e3079) and the run for 5c249b5 failed in `./tools/check.sh` with "Stale Xcode project: project.pbxproj. Run xcodegen generate." The CI checkout is `ci-runner/_work/veyrandi/veyrandi`.
- `python3 tools/verify-project.py` failed the same way in a detached worktree at b1e3079.
- `xcodegen generate` in this worktree changed only two lines: the folder reference of the local package was renamed from `review-integration` to the worktree name `great-sanderson-71811a`, with a new object ID. The history of `project.pbxproj` shows the names `veyrandi`, `fix-foundation`, `fix-calculation` and `review-integration`.
- `excludeFromProject: true` gave identical output in directories named `veyrandi` and `other-name`, but it also removed the `XCLocalSwiftPackageReference` of the package, so it was not used.

## TDD

| step | command | result |
| --- | --- | --- |
| red | `python3 -m unittest tools/tests/test_verify_project.py` with `tools/verify-project.py` from HEAD | 4 failures: the `some-worktree` copy is stale, the message names `xcodegen generate`, `--write` is not supported, an unknown argument gives no usage message |
| green | same command with the changed tool | 4 tests OK |
| worktree | `python3 tools/verify-project.py` in this worktree (`great-sanderson-71811a`) | "Xcode project matches project.yml." |
| CI name | the check in a copy of the checkout named `veyrandi` | "Xcode project matches project.yml." |

The regenerated `project.pbxproj` differs from HEAD only in the name and ID of the local package folder reference (`review-integration` to `veyrandi`). The shared scheme does not change.

## Checks

| command | result |
| --- | --- |
| `python3 tools/verify-skills.py` | "Verified 23 skills, licenses, resources, and discovery link." |
| `./tools/check.sh` in this worktree at base b1e3079 | pass in full, including "Xcode project matches project.yml." and 188 tool tests |
| `./tools/build.sh` at base b1e3079 | "Xcode project matches project.yml." and "Unsigned Simulator build passed." |
| `./tools/check.sh` after the move onto main at 332506e | pass in full after the move onto main at 332506e: "Xcode project matches project.yml.", 188 tool tests, 1691 tests in 278 suites plus 178, 91 and 9 in the other targets, production line coverage 96.46 percent |
| `./tools/openspec.sh validate pin-xcode-project-checkout-name --strict --no-interactive` | valid |
