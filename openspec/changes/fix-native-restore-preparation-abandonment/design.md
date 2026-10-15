# Design
Use abandonRestore(originalReview, expectedCurrentRegistryBasis). The canonical digest binds operation/archive/authority/source/destination identities. The real adapter reads current registry and original source identity/access under ordered source+registry+intent gates. Accepted/deleted same-digest receipts reconcile before any cancellation write. Pending records must match the digest; checked absence creates a cancellation-only record. No decrypted archive or recovery code is stored in that record. It prevents retain, execute and direct restore of the same cancelled operation.

Native discard obtains the published review or immutable candidate review. It never mints another review. Successful authoritative abandonment clears only that Session candidate/review/intent; blocked abandonment leaves all original fields retained. An accepted original is shown as Saved instead of erased.

Public boundary: actual NativeDataRestoreSession with real SwiftData registry, CryptoKit protection, real temporary backup file and exact captured original identity, plus controlled write-phase faults. Native fault adapter is restricted to an isolated DEBUG UUID and must call actual adapters; no fake live success.

## Current Main reconstruction

Integrate narrowly against Main571e1a01. Preserve current archive/provenance schemas and all Entry/notification configuration. App adds only an isolated DEBUG real-write-phase fault decorator and uses the same recovery store for Session and recovery helper. Native fixture dependencies are the observed File View bounded-navigation patch and exact discard confirmation firstMatch. These test-navigation changes are separate from product authority and cancellation.
