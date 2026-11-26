# Verification

## Financial behavior and storage

- `NativeSyncConflictChoiceTests` and `NativeSyncMergeOrderTests` exercise an earlier rejected edit, a valid edit after a backward clock change, and deterministic replay.
- `LedgerActivityTests` checks both the movement and the missing-date result for a record excluded from reports. `NativeRecordLinkTests` exercises allocation across purchases and cumulative category rounding.
- `NativePairedTransferTests` interrupts a two-book transfer after its durable decision, reopens both books, and checks both balances and access scopes. The iPhone Simulator UI test `NativeRecordPageTests/testOneRefundCreditsTwoPurchases` records a refund against two purchases.
- `NativeDataArchiveTests`, `NativeLocalRegistryBootstrapTests` and `NativeSyncEngineTests` exercise equivalent JSON, malformed input, retained source history and sync under a new book identity. Restored analysis remains readable as source evidence. A cross-rate still requires quotes with the same provider and reference date.
- `NativeSyncRelatedTests` exercises book and private data, conflicts, key rotation, lazy fetching, and removal through a local transport. `SharedCommandPermissionTests` checks mixed permissions. CLI tests start separate processes and check that all accepted writes survive reopening.
- `NativeExpiredLedgerStorageTests` and `NativeSyncPurgeTests` cover local expiry, attachment cleanup and replay after expiry. Deleting an existing backup file is a separate user action.
- On an iPhone 18 Pro Simulator running iOS 27.0, all 10 `NativeLocalBookCreationRecoveryTests` passed. The tests reopen SQLite and inspect the protection classes of the store directory, database, WAL and SHM. They also verify that stronger classes survive reopening. This simulator maps a request for no protection to class C. Access to bytes before the first unlock after a physical device restart was not tested.
- On the same Simulator, all 12 `NativeRecordLinkTests` and the two-purchase refund UI test passed. Generic iOS Simulator and native macOS app builds also succeeded. No live CloudKit accounts or physical devices took part.

## Measurements

macOS Debug, local SwiftData stores, synthetic expenses. Each write adds one expense to an open book. The original audit seeded the book in one command. The longer workload creates a separate receipt for each historical expense. These workloads have different storage costs.

| Workload | Before | After |
| --- | ---: | ---: |
| Write after one batch of 100 expenses, median of three | 34.31 ms | 3.19 ms |
| Write after one batch of 1,000 expenses, median of three | 560.45 ms | 4.92 ms |
| Write after 15,000 individual receipts, median of three | 1,287.12 ms | 68.34 ms |
| Replay one late expense among 1,000 receipts, one run | 153.93 s | 0.744 s |
| Replay one late expense among 15,000 receipts, one run | Exceeded 30 s | 11.291 s |
| List metadata for 16 attachments of 4 MiB each | 284.5 ms | 7.6 ms |
| Peak process footprint for that list | 138.3 MiB | 5.7 MiB |
| SQLite file for the 1,000-receipt compaction fixture | 4,554,752 bytes | 3,473,408 bytes |

Independent expenses use incremental validation. Commands with linked financial effects or intersecting edits use full validation. The replay measurements do not establish an upper latency bound.


The final repeat used storage revision `4a2ea2f15`, which checks for book deletion across processes. Its three 15,000-receipt writes took 99.83, 68.34 and 61.34 ms. The previous repeat gave a median of 87.47 ms and replay took 19.396 s. The 1,000-receipt replay, attachment and size figures come from the checks for their respective changes.

## Integrated checks

- `build-gate -- ./tools/check.sh` passed with the pinned project tools and the installed Apple Metal toolchain selected for SwiftPM. All 5,453 Swift tests and all 498 Python tests passed. Production line coverage was 95.81% (79,760 of 83,244 lines) against the 95.75% floor.
- Local CloudKit record and asset tests checked scoped record IDs, conditional writes, quota errors, size limits and removal of staged files on success and failure. The two-process deletion test confirmed that a process with an already-open ledger cannot write after another process deletes the book.
