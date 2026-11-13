# Tasks

## 1. Local store

- [x] 1.1 Keep space, device and owner identifiers in `local-identity.json` beside the stores; fail closed for a store without it.
- [x] 1.2 Rename the personal store root to `Veyrandi/local/` and remove the UserDefaults identity keys, without migration.
- [x] 1.3 Read every per-book store file name from one list in the app, deletion, restore staging and restore install.
- [x] 1.4 Stop read-only ledger reads from writing the identity row.

## 2. Time zones

- [x] 2.1 Recalculate the daily reminder after a device time zone change; keep an explicit saved zone.
- [x] 2.2 Route review clocks, the planning review check and the reminder adapter through the canonical zone check and one day conversion.

## 3. Verification

- [x] 3.1 Add focused tests for the identity file, deletion of every store, read-only reads, reminder zone changes and the day conversion.
- [x] 3.2 Run focused and full package tests, lint, the app build and strict OpenSpec validation; record results in `evidence.md`.
