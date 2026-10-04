# Life, reports and integration audit evidence

## Scope

Reviewed the session implementation from `0fc780f` through `3f69424` in
`Domain/Life`, `Domain/Reporting` and `Domain/Integration`, excluding analytics
calculations and evidence matching owned by another worker. Reviewed the current
capital-life and service specifications, product decisions, domain/data contracts,
and the relevant public-boundary tests. The audit covers Core records and pure
calculations; it does not prove storage, encryption protocols or provider execution.

## Standards review

Confirmed scope failures in habit and work read capture. The habit schedule accepted
a recurrence with the correct ID from another space. A removed foreign shift was
captured under the local space because scope validation followed lifecycle selection.
All supplied shifts and recurrence rules now require the calculation space before
selection or capture. Removed recurrence rules cannot create habit slots.

Reviewed exact money use, typed references, lifecycle selection, record invariants,
public result retention, backend-free boundaries and absence of secret fields.
No production dependency, UI, network or persistence change is included. A lint
finding in the new bill validation was fixed by extracting the accepted-actual
claim check. All ten owned changed Swift files pass strict formatter checks.

## Specification review

- Accepted bill conversion: market FX incorrectly changed native actual capacity.
  USD 20 at accepted EUR 2/USD covers EUR 40. A reporting rate EUR 3/USD previously
  rejected the valid claim. Direct and inverse accepted rates now yield the same result.
- Future bill caps: two future claims of USD 40 each could cover one USD 60 actual
  because the as-of filter ran before cap checks. All effective claims now validate
  native actual and share capacity first. A valid future claim leaves today's
  receivable unchanged.
- Standalone tax request retention: the old exact-only result lost its request
  base/date and captured no rule fields. `ManualTaxCalculation` now retains its
  typed `ManualTaxInput` and separate exact `calculation`. Captured true rule
  fields include method, rate/fixed amount and effective bounds. Distinct scenario
  bases do not create conflicting synthetic fields under one rule identity.
- Current archive coverage: seven new record types were absent from the closed
  family map. Restore review rejected each correctly covered record. Added six
  planning types and `BillSettlement` to their respective families. Wrong-family
  coverage still fails. A source inventory check found no other unmapped
  `DomainEntity` declarations.

Report review covered component/split/account selection, category descendants,
tag/context associations, context caps, full-reference union, date roles, financial
cutoff, accepted FX for shares, reporting FX for signed cash, missing coverage,
grouped totals, drill-down and aligned comparisons. Life review covered hourly,
fixed and piece pay, overtime/breaks/deductions, shopping discount/tax, business
purpose and caps, manual tax, bill participants/receivables/settlements, habit slots
and warranty date status. Integration review covered grants, key descriptors,
source checkpoints, scoped consent/manifests, provider outcome evidence, automation,
settings, reminders, export and restore. No additional confirmed defect in these
reviewed boundaries remains.

## Rejected hypotheses and limits

- A bill conversion of 1 at 0.333 against a posted native amount 0.33 remains an
  exact cap failure. Bill requests do not declare a posting quantization policy.
  Adding an implicit rounding tolerance would violate the explicit numerical
  boundary. Funding/card requests support an explicit posting policy and retain
  its residual separately. This audit does not add a new bill policy.
- Future manual tax dates are scenario inputs, so they are not filtered like actual
  receipts. Warranty status is informational, not evidence of legal cover.
- Overlapping full-reference contexts are views, and their union selects an actual
  once. Apportioned contexts have an aggregate cap. This behavior is intentional.
- Security descriptor validation is local consistency validation. It does not prove
  cryptographic verification, enforced remote authorization or active cloud sync.

## Observed TDD and checks

| Command | Result | Coverage |
| --- | --- | --- |
| `swift test --filter LifeAuditRegressionTests` | Red, exit 1; 3 tests failed after successful compilation | Accepted FX, foreign recurrence, removed foreign shift |
| Same command after extending tests | Red, exit 1; 5 tests / 6 issues | Direct/inverse FX, removed recurrence, future global actual cap |
| `swift test --filter 'LifeAuditRegressionTests\|BillBoundaryTests\|BillCalculationTests\|LifeWorkTests\|HabitWarrantyTests'` | Green; 21 tests in 5 suites | Fixed rules and existing bill/work/habit regressions |
| `swift test --filter ArchiveRecordFamilyAuditTests` | Red, exit 1; 2 tests, 7 issues | All seven missing family entries; wrong-family check passed |
| `swift test --filter 'ArchiveRecordFamilyAuditTests\|ServiceOutcomeTests'` | Green; 11 tests in 2 suites | Correct families and existing restore/export boundaries |
| Focused life/report/integration suite selection | Green; 84 tests in 26 suites | Report, life and service boundaries listed above |
| Focused life/archive/bill selection after refactor | Green; 18 tests in 4 suites | Claim helper extraction, direct/inverse FX, future current-result exclusion |
| `swift test --filter ManualTaxCalculationTests` before the tax fix | Red, exit 1; 1 compiled test / 4 missing-field issues | Rule method, rate and effective dates absent from retained inputs |
| `swift test --filter 'ManualTaxCalculationTests\|BusinessCalculationTests\|BusinessBoundaryTests\|FinancialSnapshotIntegrationTests'` | Green; 12 tests in 4 suites | Typed request retention, missing fixed FX, independent bases, business and snapshot projection |
| `xcrun swift-format lint --strict` on ten owned changed Swift files | Passed, exit 0 | Production and regression formatting |

Logs are local artifacts: `.local-output/audit-life-red.log`,
`audit-life-red-extended.log`, `audit-life-green.log`, `audit-archive-red-all.log`,
`audit-archive-green.log`, `audit-life-reports-integration.log`,
`audit-life-final-green.log`, `audit-tax-retention-red.log`, `audit-tax-final-green.log`. The parent runs final combined repository and
Simulator gates. Focused checks above are TDD evidence, not completion evidence.

## Independent review follow-up: accepted rate dates

The final independent review found another instance of accepted-rate selection
at a later report date. The sibling check found two confirmed failures:

- Business allocation: USD 40 accepted as EUR 32 could be rejected after a later
  opposite-direction parity observation was selected from the event's annotations.
  Both direct and inverse historical accepted observations reproduced the failure.
- Report attribution: a historical USD 10 to EUR 8 transfer changed account shares
  from one half each to 5/9 and 4/9 when the report cutoff included a later parity
  observation. Reporting FX and the signed cash values were separate from this error.

Added and strictly validated both scenarios before changing production behavior.
Business claims and report account shares now select accepted observations on the
actual event's financial date. The bill validator already uses that date. A source
scan of all `conversionRates` uses in Life and Reporting found these three sites
and no further sibling. Market conversion still uses its stated report cutoff.
Future actual allocation caps still use the future actual's date and do not make
earlier profit include that actual.

| Command | Observed result |
| --- | --- |
| `swift test --filter BusinessBoundaryTests/acceptedClaimRateIsSelectedOnActualDate` | Runtime red, exit 1 after compilation; one parameterized test, two failures |
| `./tools/openspec.sh validate audit-financial-engine-integrity --strict` before business fix | Passed |
| `swift test --filter FinancialReportExchangeTests/laterAcceptedObservationCannotRewriteHistoricalAccountShares` | Runtime red, exit 1 after compilation; one failed test |
| Same strict OpenSpec validation before report fix | Passed |
| `swift test --filter 'BusinessBoundaryTests\|BusinessCalculationTests\|FinancialReport\|ContextReport\|LifeAuditRegressionTests'` | Green; 29 tests in 10 suites |
| Strict formatter check on the four follow-up Swift files | Passed |

Logs: `.local-output/audit-business-rate-date-red.log`,
`audit-business-rate-date-spec.log`, `audit-report-rate-date-red.log`,
`audit-report-rate-date-spec.log`, `audit-accepted-rate-date-final-green.log`.
These are follow-up TDD checks; the parent repeats final combined gates and review.
