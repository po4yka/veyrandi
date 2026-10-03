# Design

## Context

The shared Core target contains product identity only. The approved domain/data
contracts define the full target model; none is connected to the app shell.
See proposal.md and the five capability deltas for scope and observable rules.

## Goals / Non-Goals

**Goals:** Public immutable Swift values and records for all documented families,
with typed references and explicit validation. Pure calculations cover the local
invariants needed to use these records safely.

**Non-Goals:** Persistence, encoding formats, command execution, UI flows, provider
calls, crypto implementation, CloudKit authority, migrations or legacy adapters.
These require distinct acceptance evidence and remain separate later work.

## Decisions

- Keep all types in CostOfLifeCore, split by Primitives, Ledger, Planning, Capital,
  Life and Integration. The existing target consumes subdirectories. Add no module
  or package. Value structs/enums are Sendable; immutable fields protect accepted
  bases. Use reference classes only when identity/state actually requires one.
- Use generic EntityID<Entity> and ScopedReference<Entity>. These bind relation
  target types at compile time. RecordMetadata holds space, revision, timestamps
  and lifecycle. Space is a parent-owned common record. Runtime checks still
  validate referenced records and same-space ownership.
- Use an ExactDecimal value around checked Foundation decimal operations, with
  strict string parsing and exact round-trip validation. Finite representation
  limits reject values explicitly; there is no product amount ceiling. Currency
  has code and minor-unit metadata. Money combines them and rejects unlike sums.
- FinancialDate is a Gregorian day, not a local midnight instant. DateRoles keeps
  financial day, local/instant/zone, booking/value and recording times separately.
- Constructors validate intrinsic constraints. Aggregate validators take the
  explicitly selected records needed to check references, cycles and totals.
  They never fetch, save or mutate other aggregates.
- Synthesized serialization can bypass validated constructors. Do not add Codable
  to domain records in this change; adapters will map validated current-format
  DTOs when durable storage is authorized. Do not add migrations.
- Security records carry opaque handles, wrapped bytes and public descriptors,
  not keys or credentials. Validation proves model shape only, not encryption,
  remote enforcement or provider eligibility.

## Public test boundaries and ownership

The authorized user request and validated specs select public Core constructors,
validation methods and pure calculations as the test seams. No test reaches into
private code or a database. Use literal expected values from the domain examples.
For a new rule, first observe an assertion fail on compileable basic behavior,
then add the missing invariant. Compiler errors do not count as red evidence.
Passive field records need inventory review; avoid tautological getter tests.

Parent owns Primitives, Space, shared errors, graph generation, integration review
and gates. Ledger worker owns Ledger and its tests. Planning worker owns Planning,
Capital, Life and their tests, including CalculationSnapshot. Integration worker
owns Integration and its tests. Workers write separate evidence files; the parent
summarizes actual results in evidence.md. Others share the checkout; do not revert
or stage another worker's changes.

## Risks / Trade-offs

- Wide model surface -> maintain a complete model-to-code inventory, small files,
  local throwing validation and scenario tests at family boundaries.
- Wrong relations or duplicate effects -> typed scopes, explicit relationship
  validation and independent amounts; no UI-only or hidden save behavior.
- Foundation precision loss -> detect parser round-trip and arithmetic statuses;
  allow rounding only at declared calculation boundaries.
- Parallel build races -> separate worker scratch build directories; wait for
  dependent types before behavioral tests and distinguish compile failures.
- Model checks mistaken for service acceptance -> retain Planned catalog status
  and report storage/cloud/provider/runtime limits in documentation and evidence.

## Validation

Use focused Swift Testing for each red/green slice. Then run ./tools/check.sh,
./tools/analyze.sh and the complete dedicated Simulator gate after XcodeGen
includes the new test files. Review generated graph changes and structured review.
No physical device, signing, provider account, entitlement or paid request is used.
