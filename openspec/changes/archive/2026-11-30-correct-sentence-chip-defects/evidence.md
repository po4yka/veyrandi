# Evidence

Date: 2026-11-30. Branch `claude/lumen-chip-audit-bbe89c` on `origin/main` at `f1aa3f02b`. Logs are in `.local-output/` and `.local-output/chip-fix/` of the worktree. The Simulator is `iPhone 17 iOS 27.0 lumen-chip`, snapshot profile `xcode27.1-ios27.0`.

## Checks

| Check | Command | Result |
| --- | --- | --- |
| Spec structure | `./tools/openspec.sh validate correct-sentence-chip-defects --strict --no-interactive` | Valid |
| All specs | `./tools/check-specs.sh` | Exit 0 |
| Token gate | `python3 tools/color_tokens.py --check --gate` | Exit 0. It checks the name on the flat fill of the Uncategorized color in each mode |
| Lint | `mise exec -- ./tools/lint.sh` | Exit 0 |
| Repository rules | `python3 -m unittest tools.tests.test_repository_rules` | Exit 0 |
| Tool tests | `mise exec -- python3 tools/run-python-tests.py` | Exit 0, 607 tests |
| Host tests | `./tools/test-ios.sh unit VeyrandiMotionTests/LumenChipMathTests VeyrandiCardTests/DifferenceRegressionTests` | Exit 0, 19 of 19 (`tests-unit-20261130T062207Z-20842.log`) |
| Recording | `./tools/record-snapshots.sh` | Exit 0, 73 candidates verified. Two files are new; the other 71 references did not change |
| Snapshot comparison | `./tools/test-ios.sh snapshot VeyrandiSnapshotTests/DifferenceCardSnapshotTests` | Exit 0, 19 of 19 (`tests-snapshot-20261130T062722Z-34724.log`) |

A first run of the host tests and the recording stopped with "No space left on device" while other sessions built. The table has the second run.

## Scenarios

| Scenario | Evidence |
| --- | --- |
| Space change | `App/NativeAppView.swift` gives `AppShell` the identity `ledger.spaceID`; the host test `memory` shows that a new `ChipMemory` returns no old entry, so a new view plays no cast. No test changes the space |
| Middle of the cast | The reference `testSentenceCastMiddle`: the bead in its turn with the two colors, the new name behind the front, and the old amount before the front |
| Reduce Transparency with an account chip | The reference `testSentenceReduceTransparency` and the host test `fillSelection` |
| Reduce Transparency, Increase Contrast | The references `testSentenceReduceTransparency` and `testSentenceIncreaseContrast` |
| The other scenarios of the two motion requirements | No change of behavior; the evidence of `replace-sentence-chip-with-light-bead` stays |

## Not verified

- The host test `flowForm` and the new references were not run against the code before the correction. The old form text was `flow-Optional(false)-Optional(true)`, which the test does not accept.
- A neutral chip with Increase Contrast has no reference image; the host test holds its fill selection, and the token gate holds its contrast.
- A space change in the app, a device, and the snapshot profiles `xcode27-ios26.5` and `xcode27-ios27`.
