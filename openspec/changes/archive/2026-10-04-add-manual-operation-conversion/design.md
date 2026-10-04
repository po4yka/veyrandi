## Context

ExchangeRateBasis already stores a positive exact rate and RateProvenance.manualOverride. LedgerEvent accepts a basis but requires callers to construct it. Application currently exposes provider selection only.

## Goals / Non-Goals

Support manual conversion for any distinct supported fiat pair, independently of provider coverage. Preserve accepted evidence through correction and replay. Expose an API for future UI composition. UI forms, locale text parsing, provider defaults, and new storage are outside this change.

## Decisions

- A Core factory accepts CurrencyPair, ExactDecimal or strict decimal text, FinancialDate, and optional observation time. The rate means destination units per source unit. It uses existing positivity, currency, and time validation and records Manual provenance.
- A stateless Application API validates nonzero source entry amounts, creates a manual basis, and returns the existing QuantizedMoney. It also accepts an existing basis for a common preview path. Half-even rounding uses destination minor units. A zero rounded movement is rejected.
- Ledger acceptance uses MoneyCalculations.converted so preview and accepted movements use the same exact rational multiplication. Existing immutable command replacement, revisions, and idempotency remain the correction path.
- No global rate is changed. Manual rates do not need provider enablement, credentials, or cache. No shared mutable state or new actor is needed.

## Risks / Trade-offs

Strict decimal input uses a period, no grouping, and no exponent. UI must normalize localized input before this API. ExactDecimal representability limits remain explicit errors. Callers must present direction and rounding evidence and attach the returned basis to the operation.

## Validation

Observe runtime red tests at the factory and Application boundary before minimal implementation. Cover arbitrary pair direction, exact rates, rounding, invalid and zero amounts, event acceptance, command correction, and replay. Run repository checks, semantic analysis, unsigned build, and all Simulator test layers. No migration or compatibility work is permitted before publication.
