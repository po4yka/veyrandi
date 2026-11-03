## Context
The ledger is an aggregate built only by accepted commands, stored as one snapshot per book. CloudKit cannot enforce uniqueness or atomic assembly, and its encrypted fields depend on Advanced Data Protection.

## Decisions
- **Commands, not records, travel.** One envelope per accepted command, named by its operation identity. The payload holds the command and the account units it may reference.
- **Construction.** AES-256-GCM, random 96-bit nonces, header (format, book, command, epoch 1) as authenticated data. The book key is sealed under HKDF-SHA256 of a 256-bit recovery kit. The book key and kit stay in the device-only Keychain. See docs/architecture/security-and-recovery.md.
- **One order everywhere.** Commit time, then command identity. Append when the new commands sort last; otherwise rebuild the book from all commands. A rejected command is skipped on every device and shown as a conflict on each device; it is kept for later rebuilds until dismissed.
- **Safe rebuild.** A rebuild raises the access generation, so stale reads and reviews fail. A book that its history cannot rebuild cannot turn sync on, and a rebuild that would drop records is refused.
- **Join.** The kit names the book. A kit for another book is checked against iCloud before a new local book with that identity is added and opened.
- **No push.** The app fetches on activation, after saves, and every two minutes while active; no push entitlement.

## Risks
- Not observed on devices or real iCloud accounts. The container must be created in the signing team.
- No key rotation or device revocation; anyone with the kit can read the book.
- Side stores (Overview, purchase decisions, preferences) and attachments do not sync.
- A rebuild replays all commands; very long histories cost time on each out-of-order arrival.
