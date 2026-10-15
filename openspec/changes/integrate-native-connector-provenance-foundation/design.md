# Design

## Scope and reuse

Copy the exact approved eleven source files and twelve public tests from the retained `subscription-v2-native-commit` composite onto committed `df50a50f81193fb880a2f53143cfcda8850a932f`. This is an isolated integration candidate, not a live checkout rewrite. The owned path manifest and SHA-256 hashes identify every copied file.

Reuse `SourceEligibility`, `FinancialEngineRead`, `CalculationReadBasis`, the existing real ledger repository and its ordered keyed store gates. Add no financial computation or command path. The host handles registered adapters; the persistent actor owns local connection revisions and original receipts.

## Public boundaries

`NativeConnectorRegistry` validates manifest reconstruction before discovery, pins the registered description and rejects duplicate identities. `NativeConnectorHost` prepares an explicit operation, validates exact callback identity, accepts verified read-only results and binds an explicitly selected local unit. `NativeConnectorStore` owns CAS and original-operation lookup. `SwiftDataConnectorStore` opens a per-book file under ordered ledger and connection gates, validates the actual current basis, and checks retirement inside each critical section.

Trusted host and store clocks default to `Date()`. Tests inject controlled clocks. They are sampled after awaited authorization or receipt reads and again after the before-save observer. Historical receipt lookup does not renew expiry or call an adapter. A current financial generation can be used for a newly reviewed binding or local pending cancellation only with unchanged space, store, principal and access revision. The original receipt and grant stay unchanged.

`NativeConnectorProvenanceReading.provenance(expectedBasis:)` returns immutable original evidence under that exact basis. Checked structural construction validates identity, state, continuation and explicit account bindings without reconstructing a grant. The separate Data stage must read this evidence twice under its closing-read rules, encode Set fields in canonical ordered arrays, retain private imported provenance and leave new active stores empty.

## Validation and evidence

The twelve public test files use real temporary ledger and connection stores plus explicitly controlled independent adapters. They cover disk reopen, before-save failure, read-only storage, lost acknowledgement, CAS, wrong scope, callback delay, grant expiry, manifest changes, current-generation review, permission inspection and credential-free evidence. These are contract tests, not live provider proof.

This reconstruction introduces no new implementation behavior and does not repeat historical TDD. Root has observed the copied public test families pass in the composed package bundles, as recorded in evidence.md. The original full check failed the separately corrected AI source-rejection assertions; it is not a whole-check pass. The later targeted recovery integration is green. Fresh current Main package/semantic and SDK/native gates remain required. This reconstruction task ran no compiler or device command; deleted historical log paths are not represented as available.

## Risks and deferred work

- Source grants contain opaque credential handles in the active local store; actual credentials remain adapter-owned and outside archives and logs.
- The adapter protocol has no credential-retirement or remote-revocation operation. No real adapter is shipped, so those outcomes remain unimplemented.
- Native UI, actual OAuth handoff, network origin enforcement, paging and financial import remain separate; a validated manifest alone proves none of them.
- Complete backup activation requires the separate mandatory connector Data reader/wire/restore/retirement integration. This foundation alone must not claim complete backup coverage.
- Foundation evidence uses Sets. The separate archive wire must preserve canonical ordering rather than relying on JSONEncoder sorted object keys.

## Open Questions

None for this bounded integration candidate. Concrete provider configuration remains explicitly future scope.
