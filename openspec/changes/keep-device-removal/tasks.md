## 1. Removal record

- [x] 1.1 Add the removal record, its format, and the record writer to the sync models; drop the removed flag from the device record payload. Verify: the package builds.
- [x] 1.2 Write removals from Remove device and the first sync of a fresh state, apply device records then removals on download, and accept a removal only from the creator of the device record. Verify: `NativeSyncDevicesTests` pass, including the removal-during-sync, other-account, written-over record, share-link rejoin, and join-again tests.
- [x] 1.3 Key the per-book queue by book and ledger device ID. Verify: `NativeSyncEngineTests` and `NativeSyncCopyDeletionTests` pass.

## 2. Transport and documentation

- [x] 2.1 Report the creator and the writer of each fetched CloudKit record, with the current-user placeholder mapped to this account; the test cloud records the account of each upload. Verify: the unsigned iOS Simulator build passes.
- [x] 2.2 Update the device records paragraph of `docs/architecture/security-and-recovery.md`. Verify: `tools/check-specs.sh` and `./tools/lint.sh` pass.
