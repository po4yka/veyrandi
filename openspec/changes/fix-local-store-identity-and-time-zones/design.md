# Design

## Store identity

`local-identity.json` sits in the store root with a format tag, the space, device and owner identifiers. It is written
atomically with `completeUntilFirstUserAuthentication` protection before any store exists. A later launch reads it
back and rejects a damaged file. When the file is missing but the root holds a SQLite file, the configuration throws
instead of minting new identifiers, so the existing ledger is never orphaned or rejected for an owner mismatch. The
demonstration store and the DEBUG test store use the same file; the demonstration namespace is its space identifier.
The owner display name stays a composition constant and is not compared by the store.

Keychain storage was not selected: a device-only Keychain item can outlive or miss the files it names after a restore
or reinstall, while a file beside the stores is lost and kept with them.

## Store file names

`NativeLocalBookStore` in Application lists every per-book SQLite store, the restored subset and the imported sources
file. The app, book deletion, restore staging, restore install and the review store read it.

## Reminder time zone

F-066 requires recalculation after time zone changes; the product baseline makes the device zone the default zone.
The app keeps the last seen device zone as a cache and checks it at mount and on `NSSystemTimeZoneDidChange`. When it
differs, the service moves a saved zone equal to the previous device zone to the new device zone and reschedules the
same local time. A different saved zone is an explicit choice and stays. A lost cache skips at most one change.

## Read-only reads

A repository built with writes or storage saves disabled reports a store without an identity row using an unsaved
identity and never inserts the row.
