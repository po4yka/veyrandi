## Verification

- `build-gate -- swift test --jobs 4 --experimental-maximum-parallelization-width 4 --filter 'NativeSync|CloudKit|NativeSharing|PersonalBookRoundTrip'` passed 189 tests. A missing recovery key stopped owner writes. Returning the key allowed the pending edit to sync. A remaining recovery record alone did not count as a data zone.
- The subscription test used real CloudKit subscription objects. Both database scopes requested silent delivery even when one save failed.
- The sharing test used two SwiftData books, CryptoKit and a test authority. Each device resolved the other author's name. A failed participant lookup kept the published identity.
- Debug builds of the `Veyrandi` scheme for iOS Simulator and the `VeyrandiMac` scheme for macOS passed with `build-gate -- xcodebuild -jobs 4` and code signing disabled.
- SwiftLint, Swift format, project verification and the English and Russian recovery message checks passed.
- Live APNs delivery and CloudKit sharing between two signed Apple accounts remain unverified.
