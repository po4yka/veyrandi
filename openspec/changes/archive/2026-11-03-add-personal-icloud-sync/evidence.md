# Evidence

All checks ran on 2026-11-03 in the worktree branch `feat/experience-batch`.

| Check | Command | Result |
| --- | --- | --- |
| Sync engine with two and three synthetic devices | `swift test --filter NativeSyncEngineTests` | 9 tests passed: join rebuilds the same book; iCloud records hold no readable content; the marker clears after acknowledgement; wrong kit, other book, and second Turn on change nothing; two offline edits converge with conflicts on both devices; conflict origin follows the source of the command; dismissing keeps devices equal; a failed Turn on keeps no key and can be retried; a tampered record is counted and never applied; no account changes nothing |
| Construction | `swift test --filter CryptoKitSyncCryptoTests` | 2 tests passed: book, object, and epoch are authenticated; a wrong key, a wrong kit, or another book fails; key and kit are redacted |
| Marker state | `swift test --filter waitingToSyncFollowsTheLatestSyncStatus` | Passed |
| Full package tests | `swift test -Xswiftc -warnings-as-errors` | 4071 passed; `FXTransportTests.hugeBodyInChunksIsReturnedQuickly` (under 1 s) failed under full-suite load and passed alone; this change does not touch that module |
| App compile | `xcodebuild -project Veyrandi.xcodeproj -scheme Veyrandi -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build` | Exit 0, no warnings in changed files |
| Project graph | `python3 tools/verify-project.py --write` | Exit 0 |
| Lint | `swiftlint lint --strict` and `xcrun swift-format lint --strict` on the changed files | No finding |

## Independent security review

A read-only reviewer read the whole patch against the security contract and found 11 defects. All are fixed:
- Dismissing a conflict could split books; dismiss now only hides the message.
- Turn on created the key record before saving the key; the key is now saved first, and an interrupted Turn on resumes.
- Conflict origin used journal membership; it now follows where the command came from.
- A same-book join skipped the rebuild check.
- Status was not updated after a join whose first sync failed.
- An expired change token stopped sync.
- Unreadable records were not kept counted.
- Text selection could copy the kit without local-only and expiry.
- A failed join for another book could leave an empty book; the key is now joined first, and the book is created last.
- A cancelled sync showed a false error.
- A rejected command that was never uploaded could be lost; held commands are now uploaded.

The rebuild check now also compares trash and revision history.

## Gaps

- Not observed on a real device, a real iCloud account, or with and without Advanced Data Protection. The owner declined Simulator access in this session; the CloudKit transport is compiled, not exercised.
- The container `iCloud.dev.po4yka.veyrandi` must be created in the signing team.
- No key rotation, device revocation, or reset when the kit and all devices are lost; anyone with the kit can read the book.
- Deleting a local book keeps its sync key, kit, and state on the device.
- Side stores (Overview, purchase decisions, preferences) and attachments do not sync.
