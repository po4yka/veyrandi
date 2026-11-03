## Why
The "Waiting to sync" marker had no transport, so it never showed. The owner asked for iCloud sync. The security contract requires end-to-end encryption that does not depend on Advanced Data Protection, opt-in, a user-held recovery kit, and no silent overwrite.

## What Changes
- Personal iCloud sync of one book: each accepted command is an AES-GCM envelope in a private CloudKit zone; only devices with the book key can read it.
- Turn on creates the book key and a recovery kit that the person confirms; another device joins with the kit, as the same book or as a new local book.
- Every device applies commands in one fixed order and rebuilds when needed, so all devices keep the same book; a rejected command is a visible sync conflict.
- The row marker shows records that iCloud has not acknowledged; Settings > This space > iCloud sync shows status, conflicts, Sync now, the kit, and Turn off.

## Capabilities
### Modified Capabilities
- `local-data-services`: personal iCloud sync.

## Impact
VeyrandiApplication (sync engine and models), VeyrandiIntegrations (CryptoKit, Keychain, CloudKit), VeyrandiPersistence (merge and rebuild, payload, state file, joined book creation), VeyrandiUI (session, settings, marker), App (composition, entitlement for `iCloud.dev.po4yka.veyrandi`). No dependency. The privacy manifest does not change: data goes only to the person's private iCloud database, encrypted, and the developer cannot read it.
