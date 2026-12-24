---
paths:
  - Sources/VeyrandiCore/Domain/Calculation
  - Sources/VeyrandiCore/Domain/Reporting
  - Sources/VeyrandiApplication/Reporting
---
# calculation-foundation Specification

## Purpose
Execute checked and explainable calculations over one consistent resolved financial basis for all application consumers.

## Requirements

### Requirement: Consistent resolved calculation basis
Each execution SHALL bind one space, principal, store identity, read generation, access revision, query, original values, input revisions, date basis, source vintages and explicit missing coverage. Conflicting identities, duplicated field names, mixed read bases, trash inputs, unresolved required dependencies and incompatible selected dates MUST fail or yield explicit unavailable coverage. Missing bank dates MUST NOT fall back silently.

#### Scenario: Complete and stale input basis
- **WHEN** EUR 12 and EUR 8 are resolved under one current read basis
- **THEN** execution can use both inputs with their captured revisions
- **AND** a mixed generation, wrong space, stale access revision or trashed input is rejected

#### Scenario: Explicit forecast horizon
- **WHEN** forecast eligibility is requested
- **THEN** the query must name a forecast or scenario and an explicit bounded period
- **AND** future financial and selected dates must stay inside that horizon

#### Scenario: Missing date or selection
- **WHEN** a required selected record or its requested bank date is absent
- **THEN** the basis retains a specific missing-coverage reason
- **AND** execution cannot claim a complete known result from that absent value

### Requirement: Typed deterministic arithmetic execution
The executor SHALL validate a bounded acyclic program and perform exact scalar, quantity, money, ratio and conversion arithmetic using resolved fields and explicit rounding. Every field and intermediate result MUST retain its unit. Currency mismatches, missing references, cycles, zero division and invalid output precision MUST fail without a partial accepted result. Ordering SHALL be stable and independent of input array order.

#### Scenario: Same basis produces reproducible results
- **WHEN** a program adds resolved EUR 12 and EUR 8 and is executed with permuted input storage order
- **THEN** both executions return EUR 20 with the same ordered trace and input basis

#### Scenario: Explicit recurring money quotient
- **WHEN** a program divides EUR 10 by scalar 3 under two-place half-even quantization
- **THEN** the result is EUR 3.33 and its trace retains exact 10/3 and the rounding policy

#### Scenario: Invalid programs fail
- **WHEN** instructions form a cycle, reference an unknown field or combine EUR and USD
- **THEN** validation or execution returns a typed failure and no executed snapshot

### Requirement: Explainable coverage and dependency freshness
Every result SHALL retain used inputs, formula identity and version, step results, rounding, rates, assumptions and coverage. Strict missing-input evaluation SHALL be unavailable. An explicitly selected partial aggregate SHALL identify omitted inputs and remain partial. Freshness checks MUST detect changed input, access or query-membership basis, including inserted matching records. Historical results MUST remain immutable.

#### Scenario: Strict and partial totals
- **WHEN** one known amount is EUR 20 and another requested amount is missing
- **THEN** a strict sum is unavailable
- **AND** an explicitly partial sum is EUR 20 with the missing input identified

#### Scenario: New matching input changes freshness
- **WHEN** the store generation changes after a matching record is inserted
- **THEN** the retained execution reports a stale basis
- **AND** its captured input values and result remain unchanged

#### Scenario: Missing selected data cannot be hidden
- **WHEN** a query has missing coverage but a program returns a literal or ignores the missing field
- **THEN** the result remains unavailable unless an explicit partial aggregate identifies those omissions
- **AND** a known field in the same record remains usable by that partial aggregate

### Requirement: Financial calculation trust boundary
Core calculation SHALL be deterministic and have no storage, network, authorization-grant or posting side effects. A read basis SHALL be a trusted adapter assertion, not proof of authenticated remote access. Consuming AI and exports MUST continue to enforce their existing disclosure scopes and lifecycle checks.

#### Scenario: Calculation cannot grant disclosure
- **WHEN** an evaluated snapshot is presented under insufficient AI consent
- **THEN** the existing context validation rejects that disclosure
- **AND** creating the calculation changes no ledger or service state

#### Scenario: Declared units and missing pointers keep their scope
- **WHEN** a missing-data literal contains another space's pointer, or an all-missing sum declares another space's asset unit
- **THEN** execution fails with a scope mismatch
- **AND** the missing-dependency owner and target are both checked

#### Scenario: Retained unused fields need disclosure
- **WHEN** a snapshot retains a plans field or private document field that the program did not use
- **THEN** context disclosure still requires its captured domain and private-document scope

### Requirement: Reports over a long history
A report SHALL use one read basis and preserve exact totals and required references when history exceeds a single calculation input batch.

#### Scenario: Large book with a narrow or broad selection
- **WHEN** the person selects an empty interval or the full month of a book with 100000 simple expenses
- **THEN** the report returns the selected rows and totals without dropping a record or failing on the size of the history

### Requirement: Daily values and period totals in Analytics

An Analytics report SHALL use one filtered financial report for the daily values, daily average, income sources, and period rows. If conversion is incomplete, the daily average SHALL be unavailable.

#### Scenario: Filter the report by category

- **WHEN** a person selects one expense category
- **THEN** the source identifiers of the daily values agree with those of the period rows and the selected category
- **AND** an income outside that selection is absent from the chart

### Requirement: History of one category

The history of one category SHALL use one report for the shown period and the earlier periods, so its total SHALL equal the row of the category in the Analytics report. An earlier period SHALL count only its same days: the days of the shown period that have passed. In a year, a same day SHALL be the same date, and 29 February SHALL compare with 28 February. An earlier period that starts before the first record or opening balance of the book SHALL NOT be in the history, and a period before the first record of the category SHALL NOT be a zero. The history SHALL read at most 8 weeks, 6 months, or 3 years.

The usual level SHALL be the median of the same days of three earlier periods or more. With fewer periods, the comparison SHALL be with the period immediately before. In the time unit, the usual level SHALL be the median of the work time of the same periods and days. A custom period and a period that has not started SHALL have no comparison. A record with no rate SHALL give no levels and no comparison for its period.

The parts SHALL be the payees of the records, or the place when a record has no payee: all of them up to six, or the five largest and one rest. The records without a name SHALL be in the rest. When the names do not give two parts, the parts SHALL be the payments of a repeating plan or a subscription and the other records. The parts SHALL add up to the total, and one part alone SHALL NOT show.

The history SHALL name the budget envelope of the category only for the current period of a report with no filter.

#### Scenario: Usual level of a month in progress

- **WHEN** three earlier months or more have records and the month in progress has 24 days
- **THEN** the usual level is the median of the totals of the first 24 days of these months

#### Scenario: Two earlier months

- **WHEN** the book has two complete earlier months
- **THEN** the comparison is with the same days of the previous month

#### Scenario: Partial first month

- **WHEN** the first record of the book is on day 10 of a month
- **THEN** that month is not in the history

#### Scenario: Seven payees

- **WHEN** the records of the category have seven payees
- **THEN** the parts are the five largest payees and one rest, and they add up to the total
