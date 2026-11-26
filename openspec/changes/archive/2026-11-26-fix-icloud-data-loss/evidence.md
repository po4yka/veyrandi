## Verification

- `build-gate -- mise exec -- swift test --jobs 4 --experimental-maximum-parallelization-width 4 --filter 'Sync|CloudKit|CloudCopy|NativeDeviceSharing'` passed 150 tests. After a failed state write, a second sync recovered the losing edit. A second ledger received a large expense between two small expenses. A stale deletion left the replacement intact. A change of account prevented confirmation.
- `build-gate -- ./tools/test-ios.sh ui VeyrandiUITests/NativeDataDeletionTests/testICloudCopyDeletionStatesTheLimitAndResolvesAnUnknownResult` passed on iPhone 17e, iOS 27.0, with one test and no failures. The app used the synthetic transport. The first run on iPhone 17 stopped before deletion because its keyboard was outside the application window.
- SwiftLint and Swift format passed for the changed Swift files.
- The tests used local SwiftData stores, CryptoKit, CloudKit record and asset objects, and a test transport. Live requests to an iCloud account and tests on physical devices remain unverified.
