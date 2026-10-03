# capital-life-models Specification

## Purpose
Provide capital and life-tool records whose estimates and valuations remain separate from actual cash.

## Requirements

### Requirement: Complete capital and life record families
The domain SHALL model debt and terms, settlements, statements, installments, assets and positions, movements, trades, cost lots and disposal, corporate actions, quotes, valuation, deposit terms, contexts and places, jobs/pay/shifts, business rates, shared bills, shopping, habits, owned items, warranties and calculation snapshots. References SHALL identify their target type and scope.

#### Scenario: Unknown inputs stay unknown
- **WHEN** an initial asset position has unknown cost or a quote is absent
- **THEN** the record retains that absence and cannot present zero as the known basis

### Requirement: Capital and life integrity
Pure validation SHALL reject inconsistent installment totals, bill shares, deposit exposure, ownership ratios, date ranges, negative quantities and invalid shift breaks. Principal, expense, interest, valuation and estimated avoided cost SHALL have separate values. Snapshot records SHALL retain immutable inputs, revisions, basis and coverage.

#### Scenario: Reconciled shares and estimates
- **WHEN** a shared bill 100 has shares 60 and 40
- **THEN** its shares reconcile without another cash effect
- **AND** shares exceeding 100 or a shift break longer than the shift fail validation
