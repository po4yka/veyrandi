## Scenario checks

- Profile read failure. `NativeProfileRecoveryTests` checks a failed read,
  dismissal, retry, intervening writes and an unavailable store.
- Listed entity identity. `NativeAgentReadToolsTests.listAndGetMatchTheCanonicalSectionsOfTheBook`
  compares all 21 nonempty sections to the book archive. It checks the ID
  of each item, including the nested debt ID, and rejects unknown IDs.
- Shared target source coverage. `test_ci_source.test_synthetic_scene_selects_both_apps`
  and `test_build_boundaries.py` check shared inputs, imports and both graphs.
- Revision-bound projections and retries. `NativeReviewedCommandExecutorRecoveryTests`
  checks the original receipt after a lost acknowledgement, reopening and
  concurrent cancellation. `LedgerIndexedExpenseTests` compares indexed
  writes to full validation and checks balances independently.
- Independent restore selections. `NativeFileSyncSessionTests` checks distinct
  bytes and lifetimes, stale selections, cancellation and hidden amounts.

## Other checks

- `./tools/check.sh` passed 6,743 package tests and 626 Python tests.
  Local host coverage was 95.86% (95,370 of 99,487 lines). The floor is 95.75%.
  `PersonalBookRoundTripTests` checks both directions of encrypted replay.
  `NativePlanningSubmissionTests` and `NativeEntrySessionTests` check the six
  submission types. `NativeSelectedFilesTests` checks truncation, replacement,
  byte limits, folder bookmarks and verified writes.
- `python3 tools/verify-project.py` matched the tracked project. The separate
  Apple target checks passed. The raw Swift structure scan reported no
  module cycle or type tangle. The allowance fell from 145 to 119 entries.
- Three independent reviews covered financial operations, entry and restore,
  and CI. Follow-up changes cover cross-window recovery, access revisions,
  stale restore selections, indexed reads and missing coverage inputs.
- `tools/test-mac.py` passed 4 logic tests and 22 UI tests with isolated
  books. English and Russian recovery, two windows, relaunch, import and
  revocation passed. The agent process could not use a revoked grant.
- `./tools/test-ios.sh` passed 3 widget resource tests and 21 iPhone UI tests
  in NativeBackupTests, NativeLongevityTests and NativePurchasePlanFlowTests.
  Four iPad UI tests covered navigation, rotation, selection and trash.
  After the last iPad change, all 96 selected iOS unit tests and both
  record pane UI tests passed. The multiple scroll views warning was gone.
  The test target VeyrandiAppTests reported no App Intents metadata.
- [Apple CI for 691dd3792](https://github.com/po4yka/veyrandi/actions/runs/49091577045)
  passed the iOS build, package tests, Mac build and store isolation checks.
  This run preceded the final iPad scroll change.

## Measurement and limits

One local run used an in-memory repository with 100,000 synthetic events,
999 linked refunds, 1,000 dates, EUR, USD, a budget and a debt. The indexed
append took 0.73 ms. Full validation took 6.17 s. Both produced the same book.
Commit through session publication took 342 ms. Reading the latest 20 events,
two balances and refund parts on the main actor took 0.30 ms. These times
exclude disk writes and display frames. Times can vary between runs.

The checks did not include the complete iOS UI suite, physical devices,
a live iCloud account or a signed distribution build.
