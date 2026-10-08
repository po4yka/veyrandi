# Design

## Context

See proposal.md. All four items change names or ordering keys. Only the time zone check (F590) and the explicit order (F23) change behavior that a test can observe; the rename (F718) and the predicate removal (F94) keep the behavior and make the contract explicit.

## Decisions

### F718 priority direction

- Two words, two directions. `rank` is lower-wins and is used by `ClassificationRule` (already) and `BudgetRule` (renamed here). `priority` is higher-first and stays only on `FundingDefinition`, where a priority is the usual way to say "serve first".
- A shared `Rank` type was considered and rejected. Two `Int` fields do not need a type, and a type would add a wrapper to every call site without a second behavior to protect.
- `BudgetRule` is the field that changes, because `FundingDefinition.priority` already has one documented direction and `BudgetRule` has the same direction as `ClassificationRule`. The change touches one initializer label, one property and its single reader in `BudgetSpending`, plus tests and docs.
- Public test boundary: reflection over the public value (`Mirror`) checks the field names, and the existing budget and funding behavior tests keep checking the directions.

### F94 liquid funding predicates

- `Account.init` throws for `liquidFunding` on a credit or investment account, and the property is `let`. So `liquidFunding == true` already implies a type that is neither credit nor investment. The extra `type` predicates in `CardPaymentEvidence`, `FundingUseResolution`, `FundingBackingState` and `CashRetentionEngine` can never change a result. They are removed so that one rule has one owner.
- No new test can observe a different result. The existing tests that build an account with `liquidFunding` for credit and investment types and expect the invalid value error pin the invariant, and the card payment, funding use, funding backing and cash retention tests pin the callers. This is a behavior-preserving refactor; the evidence says so.

### F590 time zone check

- A new internal enum `DomainTimeZone` in `Primitives` owns `zone(for:) -> TimeZone?`. It returns a zone only when the identifier is in `TimeZone.knownTimeZoneIdentifiers` or is `UTC`, because Foundation omits UTC from the list. `IntegrationValidation.requireTimeZone` calls it, so the earlier behavior of calendar preferences and reminders is unchanged.
- `ScheduleClock`, `ClockResolver` and `CapturedLocalEvent` call the same helper. `ClockResolver` is reached only through a validated `ScheduleClock`, so its check cannot be tested alone; it uses the helper for one rule.
- The default `TimeZone.current.identifier` of `CapturedLocalEvent` and `CalendarPreferences` stays. A device zone that is not canonical is rejected like any other value.

### F23 stable entity tag

- `DomainEntity` gets `static var stableTag: String { get }`. The first step adds a default that returns `String(reflecting: self)` so the order test can compile and fail first. The last step removes the default and adds one `public static let stableTag = "<TypeName>"` line to each conforming type, so a new entity without a tag does not compile.
- The tag equals the type name. It is stable because it is a literal: a module move does not change it, and a type rename changes it only if the tag is edited, which is the explicit act the finding asks for.
- `EntityPointer.typeName` is replaced by `stableTag` (pre-release: no alias). `calculationOrder` stays `stableTag + ":" + uuid`, so the gap text and the order change in one place.
- Public test boundary: `CalculationBasis` input order and the text of strict-sum gaps, with two test-local entity types whose tags sort opposite to their names. A source scan test checks that each tag equals its type name and that tags are unique, in the style of `RecordFamilyCoverageTests`.

## Risks / Trade-offs

- A type with a tag that differs from its name is caught by the scan test only for declarations that the scan pattern sees, as in the record family coverage test.
- All current entity types share one module and one name prefix, so the order by tag equals the earlier order by reflected name. No stored order exists.

## Migration Plan

None. The app is unpublished. Rollback is reverting the commits.
