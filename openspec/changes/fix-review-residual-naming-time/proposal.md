# Proposal

## Why

The first fix wave left four residual items of the cluster "naming-time". Finding F718 shows that the word priority has two directions: a funding definition funds a higher number first, and a budget rule lets a lower number win. A classification rule already uses `rank` for the lower-wins direction. Finding F94 leaves three planning predicates and one analytics predicate that exclude credit accounts from liquid funding, although `Account.init` already rejects liquid funding for credit and investment accounts. Finding F590 leaves `ScheduleClock`, `ClockResolver` and `CapturedLocalEvent` accepting legacy zone abbreviations such as EST, PST and IST, while calendar preferences and reminders reject them. Finding F23 shows that `EntityPointer` orders records by `String(reflecting:)`, which depends on the module and type names.

## What Changes

- F718: rename `BudgetRule.priority` to `rank`. A rank is lower-wins everywhere (classification rules and budget rules). The word priority is kept only for `FundingDefinition.priority`, where a higher number is funded first. Both directions are documented at the field.
- F94: remove the `type != .credit` predicates from `CardPaymentEvidence`, `FundingUseResolution` and `CashRetentionEngine`, and the `credit` and `investment` type predicates from `FundingBackingState`. The `liquidFunding` flag alone decides, because the account invariant already holds.
- F590: one internal helper resolves a time zone identifier and returns nothing for a legacy abbreviation. `IntegrationValidation`, `ScheduleClock`, `ClockResolver` and `CapturedLocalEvent` all use it.
- F23: `DomainEntity` requires an explicit static `stableTag`. `EntityPointer` keeps that tag instead of the reflected type name, and `calculationOrder` sorts by it. The tag of each type is the type name as a literal, so a rename of a type or a move to another module does not change an order unless the tag is edited on purpose. This changes the public API: `EntityPointer.typeName` becomes `stableTag`.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `planning-models`: the budget rule requirement is replaced by "Budget rule rank and lifecycle" (rank, not priority; OpenSpec cannot rename a scenario inside MODIFIED); ADDED direction of the ordering fields.
- `financial-values`: ADDED canonical time zone identifiers for every stored zone.
- `capital-life-models`: MODIFIED calculation query invariant (order by stable type tag); ADDED stable entity tags.

## Impact

Swift sources under `Sources/VeyrandiCore/Domain` (about 141 `DomainEntity` conformances get one `stableTag` line each), the matching tests, `docs/data-model.md` and the planning docs that name the budget priority. No migration and no compatibility shim: the app is unpublished.
