# Design

## Context

See proposal.md. This candidate starts from committed `df50a50f81193fb880a2f53143cfcda8850a932f` and uses approved Data paths from the retained composite. The foundation dependency is copied byte-identically and manifested separately. All unrelated committed files must remain byte-identical.

## Goals / Non-Goals

Goals: retain the complete connector family under exact source authority, preserve immutable original facts and checked destination mappings, and retire the owned active payload.

Non-goals: concrete providers, OAuth or network transport, paging, financial import, native Connections UI, restored grants, adapter-owned credential cleanup, remote revocation, or changes to Restore preparation/abandonment recovery.

## Decisions

### Required family, existing closing reads

`NativeDataSnapshotBookSource` requires `NativeConnectorProvenanceReading`. `readBooks` obtains evidence using the actual ledger read basis, checks it against that accepted source, and includes it in `NativeDataBookSnapshot`. Existing capture runs the full book read again and compares snapshots. Do not substitute a default empty family, silently skip unreadable stores, or claim atomic transactions across independent files.

### Checked canonical archive wire

The current-format book and origin wires require provenance. Scope and source-account currency Sets become sorted unique arrays. Receipt and account array order stays original. Decoding constructs checked structural evidence directly and then validates it against the captured source. It creates no `SourceReadGrant`, callback, credential handle or active connector.

### Typed private correspondence

Private restore uses the existing `LedgerRestoredBook` mapping. Original connection evidence is immutable; `NativeDataConnectorBinding` records source unit and mapped destination unit with exact currency. `requireConnectorDestinations` checks destination membership and original imported-receipt target correspondence. A second private restore maps the former destination through the new mapping while retaining original source identity. No active source store is installed from imported provenance.

### Narrow retirement and composition

Connection store constructors and reads/writes already check book retirement in the foundation. Add `connections.sqlite` and its WAL/SHM to existing owned cleanup. The App diff is only the three-line real same-ledger `SwiftDataConnectorStore` reader in the existing lazy selected-book factory. Keep `subscription-source-native` unchanged. No eager all-book startup is introduced.

### Direct contract update

`NativeDataBookSnapshot` requires `connectors`; `NativeDataOriginalSource` takes a semantically grouped context with archive identity, capture time and connector mappings. Update all actual callers in the thirteen named fixtures. `NativeLocalBookLabelTests` uses the already updated DataDeliveryFixture; subscription tests and the new AccountRow test introduce no additional Data constructors.

## Public boundaries and evidence

`NativeConnectorDataCaptureTests` proves real nonempty capture and archive decode without credentials. `NativeConnectorDataCaptureBoundaryTests` covers changed, failed and foreign closing reads. `NativeConnectorDataRestoreTests` covers first/second private copy, original typed binding retention, empty active stores, same-currency wrong-unit substitution and real retirement with old actors. Existing archive, capture, lazy-source, protected-pending, CSV and delivery fixtures remain part of integration validation.

The copy is reconstruction of previously prepared behavior, not a new implementation or new TDD cycle. Historical Root public results were reported in the prior handoff; source logs removed by cleanup are not claimed as fresh evidence. Root has observed the composed Data public test bundles and targeted recovery integration pass, as recorded in evidence.md. The original full check still failed the separately corrected AI assertions. Fresh current Main quality, SDK and native checks remain required before accepting this integration.

## Risks / Trade-offs

- Mandatory current-format fields break older unreleased archives: use fresh development/test namespaces and preserve existing files; no compatibility path.
- Adapter-owned credentials and remote revocation remain unimplemented. Local retirement here removes owned metadata only.
- Original evidence is sensitive readable content when exported to JSON. Existing reviewed disclosure/privacy gates remain unchanged.
- This stage depends on the separate eleven-source/twelve-test foundation; staging Data without it will not compile.
- Complete connector capture is not complete financial ingestion or live-source delivery.

## Open Questions

None within this bounded integration scope.
