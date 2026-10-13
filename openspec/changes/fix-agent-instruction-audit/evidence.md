# Evidence

TDD is not applicable to the guidance edits (tasks 1 to 3): they change agent instructions and skills, not product behavior. TDD applies to the verifier change (task 4.1).

## Verifier change (task 4.1)

| Step | Command | Result |
| --- | --- | --- |
| Red | `python3 -m unittest tools/tests/test_skill_integrity.py` with the new tests `test_changed_opsx_command_fails` and `test_added_or_removed_opsx_command_fails` | 3 failures: the verifier exited 0 for a changed, an added, and a removed `/opsx` command |
| Green | Same command after the `commands_sha256` check in `tools/verify-skills.py` | 10 tests OK |

## Snippet check

The changed chart descriptor sample in `ios-accessibility/references/swiftui-patterns.md` typechecks with `xcrun -sdk iphonesimulator swiftc -typecheck -swift-version 6 -target arm64-apple-ios26.0-simulator`: no diagnostics.

## Checks

| Check | Result |
| --- | --- |
| `python3 tools/verify-skills.py` after each skill commit | Verified 44 skills |
| `git diff --check 6d479eea^..HEAD` | Clean |
| `./tools/openspec.sh validate fix-agent-instruction-audit --strict --no-interactive` | Valid |
| `./tools/check-specs.sh` after the archive of 24 delta-free changes | 79 passed, 0 failed |
| `./tools/check.sh` (log `.local-output/audit-fix-check.log`) | Python tests: 2014 tests, 3 errors, all `TimeoutExpired` of headless Chrome after 120 s in mockup render tests (`test_mockup_design_audit_p2` x2, `test_root_mockup_signature` x1) under the 126-worker run; `check.sh` stopped there |
| The 3 errored tests alone (`python3 -m unittest ...` in `tools/tests`) | 3 tests OK in 98 s |
| The `check.sh` steps after the Python tests (log `.local-output/audit-fix-check-rest.log`) | Exit 0: `verify-project.py`, `verify-skills.py`, `plutil -lint`, `lint.sh`, `swift test`, coverage 93.13% against the 93.08% floor |

The mockup tests ran against a working tree with uncommitted mockup edits from another session; this change does not touch mockups. App build and Simulator lanes did not run: the change touches no app source, Xcode graph, or test target.

## Scope decisions

- Archived 24 completed changes without spec deltas as pure renames. Completed changes with spec deltas stay active for a separate review.
- The owner resolved the `ios-app-icons` license: `LicenseRef-Waterlemon-Purchase`.
- Not done: moving the SDD/TDD and validation detail out of `AGENTS.md` (the audit suggestion to cut its size by about 40%). `CLAUDE.md` duplication is removed.
