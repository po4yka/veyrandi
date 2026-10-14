## ADDED Requirements

### Requirement: Durable native expense-limit budgets
The native application SHALL create and correct expense-limit budgets through the same atomic, scoped financial command and receipt boundary as accepted ledger records. Each budget SHALL retain its exact currency, limit, original anchor, daily/weekly/monthly/yearly interval, explicit bounded planning horizon and none/positive-only/signed rollover with optional positive cap. Period identities and generated non-overlapping date ranges SHALL survive restart. Editing SHALL retain the budget identity and unchanged period identities; stale revisions and save failures SHALL preserve the accepted budget and entered values. Calculations SHALL use Core BudgetEngine and ledger records from one accepted store generation. An expense limit SHALL NOT be presented as available cash or assigned funding.

#### Scenario: Anchored custom budget survives restart
- **WHEN** a user creates a two-week EUR 150 expense limit from an explicit anchor through an explicit horizon with signed rollover
- **THEN** restart restores the same budget, cycle, currency, anchor, period identities and rollover policy
- **AND** accepted expense EUR 100 and refund EUR 20 produce spending EUR 80 and remaining EUR 70 in their period without any planning cash movement

#### Scenario: Correct budget and recover receipt
- **WHEN** a user corrects the limit on a retained budget and acknowledgement is interrupted after the atomic save
- **THEN** restart and identical retry return the original result without another budget or period
- **AND** unchanged periods keep their identities and changing the same operation payload conflicts

#### Scenario: Failed or stale budget correction
- **WHEN** storage fails, a foreign scope is selected, a period overlaps, or the expected budget or store revision is stale
- **THEN** no accepted subset changes and the draft remains available for review
- **AND** missing conversion evidence remains a calculation gap rather than complete zero

#### Scenario: Visible current budget source
- **WHEN** a user opens a saved budget in Planning
- **THEN** its cycle, original currency, dates, limit, carry and source-backed spending can be reviewed and edited
- **AND** hidden presentation does not disclose accepted monetary values through text or accessibility labels
