# Proposal

## Why

The audit of the integrations found four open items in the exchange rate adapters (E1 to E4). A latest read of a source that publishes its own dates (NBG, CBR, ECB, TBC official) is unavailable for a caller west of UTC: the bank day starts first, the table is dated after the financial date of the caller, and the cutoff excludes each row. A single-date read is not limited to the retrieval day in UTC, so a caller ahead of UTC asks a provider for a day that has not started there and gets an HTTP error. The Federal Reserve date parameters are sent as ISO dates, but the link that the Federal Reserve publishes has month/day/year dates. The specification allowed the first two results, and the owner decided to choose, for each case, the rule that is better and to make the other side agree.

## What Changes

- E1: a latest read of a dated source that supports dated reads also reads the financial date when no row of the latest table is on or before that date. Rows after the financial date stay excluded, so the read never uses a rate that is not in force for the caller.
- E3: a dated request never asks for a calendar day after the retrieval day in UTC, with one more day for NBG and CBR, which publish the next table early. This is the rule that a range already has.
- E4: a Federal Reserve request with a window sends `from` and `to` as month/day/year, an empty `lastobs` and no `type`, as the published direct download link does.
- E2 (Treasury keeps only the newest record date) is not a defect: the public data has record dates on quarter ends only. A test with the real answer shape is added; the requirement does not change.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `currency-rate-sources`: MODIFIED requirement "UTC-stamped latest rates"; ADDED requirements "Latest rate in force on the financial date", "Single date within the retrieval day" and "Federal Reserve download link parameters".

## Impact

`Sources/VeyrandiApplication/Exchange/FXRateService.swift`, `Sources/VeyrandiIntegrations/Exchange/FXFetch.swift`, `Sources/VeyrandiIntegrations/Exchange/FXRequests.swift`, the tests in `Tests/VeyrandiApplicationTests/Exchange` and `Tests/VeyrandiIntegrationsTests/Exchange`, and the spec through the delta. `FXRateService` has no production caller, so no screen changes. The live path, `NativeCentralBankRates.latest`, already reads the financial date after a latest table that is too new, so it follows the same rule. No production dependency and no migration path.
