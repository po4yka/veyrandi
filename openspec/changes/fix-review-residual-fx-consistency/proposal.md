# Proposal

## Why

The area fixes of the code review left four items in the FX application layer and its specifications. The Keychain adapter now throws `FXError.credentialStoreUnavailable` for a locked or damaged store (F169), but nothing proves that the application service and its read results keep that failure apart from `unauthorized` and `transport`. The cache guards that stop a failed or empty refresh from replacing good evidence are spread over two places and only partly tested through the service. The cache key no longer includes the currency set (F158) and needs a decision record. The `planning-models` requirement "Funding exchange selection" still says that non-reciprocal same-day rates fail as a conflict, while `financial-values` says a direct quote wins over an inverted quote of the same date, and the code follows `financial-values`.

## What Changes

- F169 remainder: add a requirement and tests that a read keeps `credentialStoreUnavailable` distinct from `unauthorized` and `transport`, both as the thrown error and as `FXRead.refreshError` on a cache fallback. The service already passes a typed `FXError` through unchanged, so this item is expected to need tests and no source change.
- Cache write paths: add a requirement and tests for every path that writes the cache. A failed refresh writes nothing, a table of another source is never saved, an older table never replaces a newer entry, and an empty table never replaces an entry that has observations. The guards already exist; the tests prove them through the service.
- F158 `FXQuery.currencies`: confirm that the cache key is `(source, period, variant)` at HEAD. The fix is commit `689c584` and the spec requirement "Canonical rate query identity" already states it. Record the item as already fixed; no new rule.
- Spec contradiction: modify the `planning-models` requirement "Funding exchange selection" so that it states one rule with `financial-values`. A direct quote wins over an inverted quote of the same date. Quotes of one orientation on one date with unequal rates still fail as a conflict, in a calculation context. A funding or forecast read holds one rate for each ordered pair, so it rejects a second one before selection. Add tests for these cases, because the funding tests assert only the direct-wins outcome.

No production behavior changes are expected. If a test turns red against HEAD, the smallest fix follows in the same commit as its test.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `currency-rate-sources`: ADDED requirements "Credential store failures stay distinct in reads" and "Failed and empty refreshes keep cached evidence".
- `planning-models`: MODIFIED requirement "Funding exchange selection".

## Impact

`Tests/VeyrandiApplicationTests/Exchange`, `Tests/VeyrandiCoreTests/Planning/FundingEngineBoundaryTests.swift`, `docs/currency-rate-integrations.md`, `docs/financial-engines.md`, and the two spec files through the deltas. No production dependency and no migration path.
