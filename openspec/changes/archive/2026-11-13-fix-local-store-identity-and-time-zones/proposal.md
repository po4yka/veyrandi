# Proposal

## Why

The 2026-11-02 non-UI code audit found data-layer defects. The space, device and owner identifiers of the local store
live only in UserDefaults, so a lost defaults entry orphans an existing ledger (H2). The store path keeps an early
slice name (L6). Per-book store file names are repeated in three places, so book deletion or restore staging can miss
a store. The daily reminder keeps the zone of scheduling time after the device zone changes (M2, F-066). Review
clocks parse zones without the canonical check and repeat one instant-to-day conversion (L1). A read on a read-only
ledger repository writes the store identity row (L3).

## What Changes

- Keep the local store identifiers in a file beside the stores. A fresh root gets new identifiers; a root that holds
  a store but no identity file fails closed.
- Rename the personal store root to `Veyrandi/local/` and drop the UserDefaults identity keys. No migration: the
  product is unreleased.
- Keep one list of per-book store files for the app, book deletion and restore staging.
- Recalculate the daily reminder after a device time zone change. A saved zone that matched the previous device zone
  follows the device; another saved zone is an explicit choice and stays.
- Route the review clocks and the reminder adapter through the canonical time zone check, with one shared
  instant-to-financial-day function.
- A read on a read-only ledger repository never writes the identity row.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `ledger-models`: durable local store identity, one per-book store list, read-only reads.
- `service-models`: reminder recalculation after a device time zone change.
- `financial-values`: review clocks use the canonical time zone check.

## Impact

App store configuration and app view, Persistence (identity file, ledger repository, deletion and staging), the
notification service, session and adapter, five Core review types and one Application review check. Stored formats
change directly without migration. No dependency change.
