## 1. Personal book sync

- [x] 1.1 Connect the native Mac target to the existing private CloudKit transport, encrypted command journal, and device Keychain.
- [x] 1.2 Enable or join a book with its recovery kit. Keep other books accessible and expose sync status and retry.
- [x] 1.3 Refresh the selected book after sync, after a local save, and while the Mac app is active.
- [x] 1.4 Show the recovery kit as a QR code on Mac and iPhone, scan it in the iPhone join screen, and copy it on Mac to this device only, marked as concealed.

## 2. Acceptance

- [x] 2.1 Test bidirectional expense delivery, offline entry, replay, and final balances with separate stores and the production encryption engine.
- [x] 2.2 Build the native Mac app and exercise its local and sync controls.
- [ ] 2.3 Verify a live private CloudKit round trip with a provisioned Mac and iPhone on the same test Apple Account. Record only synthetic expense counts and balances.

The local sync check passed 14 tests in three suites with SwiftPM. Both origin
orders produced two distinct expenses and a EUR 479.25 balance after encrypted
replay and a store reopen. The registry test rejected a wrong kit and reopened
the original funded book. The transport and key stores in these tests run in
memory. The journal and sync checkpoints use separate disk stores. The iPhone
Simulator build of the Veyrandi scheme passed with signing disabled.

The VeyrandiMac scheme passed both desktop UI tests. They opened the sync panel
in an app without a cloud profile, saved an expense, checked the privacy cover
and draft, and checked the balance and journal in two windows and after relaunch.

Live acceptance is open. A physical test iPhone and provisioning profiles
for the shared container were unavailable.

Attempt on 2026-12-05: a signed release Mac build turned on sync for a book
with one synthetic account and showed "Last sync". A signed debug build on a
connected iPhone took the recovery kit, and "Join" stopped twice with "Sign in
to iCloud in Settings to sync.": CloudKit reported no available account on that
iPhone. The owner stopped the check there, so no record crossed devices.

Recovery kit transfer, 2026-12-05: the kit sheet on iPhone and the kit view on
Mac show the kit as a QR code. The iPhone join sheet scans it with VisionKit and
accepts only a code that reads as a kit. The Mac Copy button puts the kit on
this Mac only, marks it as concealed, and removes it after two minutes, when
the kit closes, or when the app quits. The Mac kit text is no longer
selectable. `swift test --filter NativeSyncRecoveryKitCodeTests
-Xswiftc -warnings-as-errors` passed: Vision reads the QR code back as the exact
kit text. The VeyrandiMac build-for-testing with warnings as errors, the iPhone
Simulator build (`./tools/build.sh`), and `./tools/lint.sh` passed. A scan of
the Mac code with a phone camera was not run.
