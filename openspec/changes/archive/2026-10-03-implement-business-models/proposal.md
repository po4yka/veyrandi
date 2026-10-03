# Proposal

## Why

The approved domain and logical data models exist only as documentation. The app
needs public Swift business values, records, and invariant checks before storage
and application commands can use the complete model.

## What Changes

- Add exact checked money, date-only values, typed IDs, scoped references, revisions,
  lifecycle state, and financial space records to CostOfLifeCore.
- Add every business record named in the logical data model, including ledger,
  capture, planning, capital, life tools, services, security descriptors and settings.
- Add pure public validation and calculations for each model's local invariants.
  Relations that need other records use explicit validation input, not hidden I/O.
- Test valid, invalid, missing, scope, precision, and date boundaries with Swift Testing.
- Map the documentation's model inventory to code and record actual acceptance evidence.

## Capabilities

### New Capabilities

- `financial-values`: Exact finite monetary values, date roles and scoped typed identity.
- `ledger-models`: Ledger record integrity, as-of balances, reviewed evidence and replay metadata.
- `planning-models`: Obligations, recurrence, budgets, funding and purchase planning records.
- `capital-life-models`: Assets, debt, deposits and personal life records with explicit financial meaning.
- `service-models`: External, sharing, security, analysis and experience records without service execution.

### Modified Capabilities

None. Existing executable service and UI behavior is unchanged.

## Impact

Sources/CostOfLifeCore and Tests/CostOfLifeCoreTests gain public Swift values and
rules. No production dependency, new module, UI, persistence engine, network
client, cryptographic protocol, credential store or cloud entitlement is added.
Records prepare all business model families; they do not implement every product
workflow. Existing UI and catalog entries remain Planned. Fresh-format development
requires no migration or compatibility code. The owner authorizes the scoped
main commit and remote push after observed validation.
