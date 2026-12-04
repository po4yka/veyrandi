## Why

A security audit of the Mac app on 2026-12-04 found four gaps that the owner chose to close now. An edit grant can change the whole book in steps of 20 entities with no review. Any person at an unlocked Mac can show a hidden book, show the recovery kit, or make an agent token. A process that can write the grant file or a proposal file can give itself access or change a waiting proposal. The store files of a book on the Mac get no file protection class.

## What Changes

- An edit grant commits at most 100 entities in one rolling hour without review. A call above that total becomes a proposal.
- The Mac app asks for Touch ID or the Mac password before it shows a hidden book, shows the recovery kit, or makes an agent token.
- The Mac app signs the grant file and each proposal file with an HMAC-SHA256 key from the device Keychain and refuses a file with a wrong or missing tag. **BREAKING**: the two file formats change directly; a Mac build with no Keychain access has no agent access.
- Each store file of a book gets a file protection class on a Mac volume that supports file protection.

## Capabilities

### New Capabilities

### Modified Capabilities

- `agent-access`: new requirements for the hourly total of an edit grant and for signed grant and proposal files on the Mac.
- `app-shell`: the owner check of the Mac app.
- `ledger-models`: file protection of the store files on the Mac.

## Impact

`Sources/VeyrandiPersistence/Agent/NativeAgentWrite.swift`, `NativeAgentProposals.swift`, `NativeAgentGuidance.swift`; `Sources/VeyrandiPersistence/Data/NativeBookDirectory.swift`; `Sources/VeyrandiApplication/Automation/NativePersonalAPI.swift` and the new `NativeAutomationSeal.swift`; the new `Sources/VeyrandiIntegrations/Data/NativeAutomationKeychain.swift`; `Mac/` (the owner check, the agent files, the level text); `docs/architecture/security-and-recovery.md`, `docs/product-decisions.md`, `docs/architecture/ai-and-insights.md`. No new dependency. The removal of a sync device with a new kit and key stays in the parked change `revoke-removed-sync-devices`.
