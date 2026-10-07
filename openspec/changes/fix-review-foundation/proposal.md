# Proposal

## Why

A code review of the foundation area (domain primitives and numerics in VeyrandiCore) produced 27 verified findings. The most serious ones show that exact decimal subtraction, multiplication and boundary values can silently round, drop a digit or wrap an exponent, which breaks the rule that finite checked arithmetic never changes a financial value. Other findings show weak currency precision, an allocator that fails on valid weights, quadratic-to-cubic big-integer division, invisible-character names, and missing tests for the stated numeric contract.

## What Changes

- Make decimal addition, subtraction and multiplication exact or fail: limit accepted decimals to 38 significant digits and exponents -128 through 127, and compute results with the existing checked big-integer layer instead of Foundation status codes. Report division by zero as `invalidValue("division by zero")`. Hash decimals from their full canonical value. (F1, F2, F9, F10, F12)
- Derive currency precision from a pinned ISO 4217 catalog and stop depending on the OS currency list. Add a code-only currency initializer and reject a caller precision that differs from the catalog. **BREAKING**: `Currency(code:minorUnits:)` rejects mismatched precision, so the eight FX validation calls in five files and three tests that used a wrong precision change. (F3, F4, F838)
- Rebuild proportional allocation on exact integers so large or very small weights do not fail with a generic precision error, and compare recipient IDs without string allocation. (F13)
- Make quantization independent of the numerator digit count, speed up big-integer division, remove an unchecked digit parser, validate limb range, and assert the reduced-rational invariant. (F31, F728, F39, F38, F34)
- **BREAKING**: remove the unused `NumericResultPolicy` and the `policy` parameter of `MoneyCalculations.converted`. Reject a money interval scale above the currency precision. (F26, F40, F41)
- Validate display text: Space names and count-unit identifiers are trimmed, reject control and format characters, and have a length bound. (F21, F36)
- Reject a captured local event whose instant does not match its local date and time. Share one 30-day recovery window constant. (F697, F8)
- Record the clock-default decision and the allocation residual-policy scope in the docs. (F682, F654)
- Add the missing public-boundary tests for the numeric contract, allocation, decimal precision loss, date ranges, day indexes, Space names and lifecycle flags. (F742, F29, F661, F24)

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `financial-values`: ADDED requirements for bounded exact decimal arithmetic, a pinned fiat currency catalog, exact proportional allocation, consistent captured local events, bounded display text, one trash recovery window, fixed fiat conversion rounding, quantization resource bounds, money interval scale, canonical rationals and large-operand rational arithmetic.

## Impact

Sources in `Sources/VeyrandiCore/Domain/Primitives/` and `Sources/VeyrandiCore/Domain/Numerics/`, and tests in `Tests/VeyrandiCoreTests/Primitives/` and `Tests/VeyrandiCoreTests/Numerics/`. Small mechanical edits outside the owned directories: the FX validation sites that build `Currency(code:minorUnits: 0)` in Core Exchange, Application Exchange and Integrations Exchange, the ledger trash purge constant in `CommandRecoveryModels.swift`, and tests that built a currency with a wrong precision. Docs: `docs/numerical-contracts.md`, `docs/business-models.md` and `docs/domain-model.md`. No new production dependency, target, migration or compatibility path. The app is unpublished, so the breaking API changes update every call site directly.

Not changed here: the engine-internal clock default in `CardFundingEngine` (Planning area) and the FX feed handling of rejected currency codes (Integrations area). The design records both.
