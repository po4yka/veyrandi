# Design
Use abandonRestore(originalReview, expectedCurrentRegistryBasis). The canonical digest binds operation/archive/authority/source/destination identities. The real adapter reads current registry and original source identity/access under ordered source+registry+intent gates. Accepted/deleted same-digest receipts reconcile before any cancellation write. Pending records must match the digest; checked absence creates a cancellation-only record. No decrypted archive or recovery code is stored in that record. It prevents retain, execute and direct restore of the same cancelled operation.

Native discard obtains the published review or immutable candidate review. It never mints another review. Successful authoritative abandonment clears only that Session candidate/review/intent; blocked abandonment leaves all original fields retained. An accepted original is shown as Saved instead of erased.

Public boundary: actual NativeDataRestoreSession with real SwiftData registry, CryptoKit protection, real temporary backup file and exact captured original identity, plus controlled write-phase faults. Native fault adapter is restricted to an isolated DEBUG UUID and must call actual adapters; no fake live success.

## Current Main reconstruction

Integrate narrowly against Main571e1a01. Preserve current archive/provenance schemas and all Entry/notification configuration. App adds only an isolated DEBUG real-write-phase fault decorator and uses the same recovery store for Session and recovery helper. Native fixture dependencies are the observed File View bounded-navigation patch and exact discard confirmation firstMatch. These test-navigation changes are separate from product authority and cancellation.

## Opening a reconciled original
Retry, discard and result lookup may reconcile a historical accepted receipt while a different local book is selected. Preserve the immutable receipt. On explicit Open restored space, resolve its first destination by exact space and store identity from the current registry, capture current source authority, and use the existing prepareSelection/select boundary when required. Publish only a verified registry read selecting that receipt destination. Missing, deleted, foreign or changed destinations fail without mounting another book. No ledger command or restore is replayed.

Public regressions use real SwiftData stores and an actual lost-ack retained preparation. After actual restore, explicitly select the original book before retry or discard, then require Open restored space to publish the receipt destination. Both source and restored financial reads and the original receipt must remain unchanged.

## Exact destination selection recovery
Retain the reviewed selection before dispatch. Before-save failure and lost acknowledgement keep that same operation and complete reviewed payload for explicit retry through registry.select. Retry never prepares another selection. If another selection changes the current book away from both the captured source state and exact accepted target state, reject without mounting or superseding that concurrent selection. The restore receipt and both financial ledgers remain immutable.

## Accepted restore opening copy
If an accepted receipt is retained and only opening its local space fails, the error message states that restore succeeded and asks the person to retry opening. Unconfirmed restore keeps the existing original-records and pending-review message. This is a copy-only state distinction; no new state model or write boundary is added.
