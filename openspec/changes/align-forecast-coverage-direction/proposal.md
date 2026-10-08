# Proposal

## Why

The change `fix-review-residual-wiring` (F236) made `FinancialEngineRead.validatePlanning` judge a balanced `debtPrincipal` or `transferPrincipal` coverage component on its movements outside credit accounts. `ForecastRunState` still requires one sign across all movements of the component, because `ForecastRecords` carries no account types. So the forecast run rejects a card repayment that the planning read accepts as paid coverage. `docs/financial-engines.md` records this gap.

## What Changes

- `ForecastRecords` gains `accounts`. `ForecastRecords.validate` requires unique account identities in the read space, and rejects a unit whose account is not in the read with `missingReference("forecast unit account")`. **BREAKING**: a direct `ForecastRead` with units must also supply their accounts.
- `FinancialEngineRead.forecastRead` takes the accounts from the ledger, as `fundingRead` does.
- The forecast run and the planning read use one internal payer-side rule. A balanced `debtPrincipal` or `transferPrincipal` component is judged on its movements outside credit accounts in both places. Every other component keeps all its movements.
- `docs/financial-engines.md`: the forecast run follows the planning read rule; the open gap is closed.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `financial-values`: MODIFIED requirements `Single-direction coverage components` and `Ledger authority in engine reads`.

## Impact

Sources: `Sources/VeyrandiCore/Domain/Planning/ForecastRunRead.swift`, `ForecastRunState.swift`, a new internal `CoverageSides.swift`, `Sources/VeyrandiCore/Domain/Calculation/FinancialPlanningRead.swift` and `FinancialEngineRead.swift`. Tests in `Tests/VeyrandiCoreTests/FinancialEngines`, `Planning` and `Calculation`. Docs: `docs/financial-engines.md`. No new dependency, target, migration or compatibility path. The app is unpublished, so the changed contract updates every call site and test directly.
