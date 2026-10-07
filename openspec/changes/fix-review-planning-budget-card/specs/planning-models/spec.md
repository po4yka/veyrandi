## ADDED Requirements

### Requirement: Budget rule precedence and lifecycle
Budget selection SHALL apply every budget rule that has financial effect. An archived rule keeps its effect; only a trashed rule is inert. Among the rules that match one component or split, the group with the lowest priority number SHALL decide, the same direction as classification rules. Inside that group an exclusion wins over an inclusion and raises the review gap. When no rule matches, the slice is included unless an active inclusion rule exists. A trashed rule MUST NOT change the result.

#### Scenario: Archived rule keeps its effect
- **WHEN** the only include rule of a budget is archived and the ledger holds a matching expense 100 and an unmatched expense 40
- **THEN** spending is 100, not 140

#### Scenario: Lower priority number wins
- **WHEN** an include rule with priority 1 and an exclude rule with priority 5 both match an expense 100
- **THEN** the expense is counted and no review gap is raised
- **AND** the same rules with the priorities swapped exclude the expense

#### Scenario: Equal priority conflict
- **WHEN** an include rule and an exclude rule with the same priority both match an expense
- **THEN** the expense is excluded and the period lists a "budget rule review" gap

#### Scenario: Trashed rule is inert
- **WHEN** a trashed exclude rule matches an expense 100
- **THEN** the expense is counted and no gap is raised

### Requirement: Budget spending inputs
A missing-date gap SHALL be raised only for an event that holds a consumption component and passes the cutoff check. Income and transfer events without the selected date MUST NOT make a period unknown. Tag and context rules SHALL match through tag links targeting an event, a component or a split, and through effective context links targeting an event. An unsplit component SHALL match a rule through its event or component links. A trashed context link MUST NOT match. A context link with an apportioned share SHALL raise a gap and MUST NOT be counted as a full match. A tag link or context link that targets an event, component or split missing from the ledger MUST be rejected. An unclassified refund that is not selected while an active inclusion rule is restricted by category SHALL raise a gap.

#### Scenario: Income without the bank date
- **WHEN** a budget uses the bank booking date and an income event has no booking date, next to an expense of 30 that has one
- **THEN** spending is 30, remaining is known and no missing-date gap is raised

#### Scenario: Expense without the bank date
- **WHEN** an expense has no booking date under the bank booking basis
- **THEN** every period lists a missing-date gap that names the event and the period, and its remaining and ratio are unknown

#### Scenario: Tag on an unsplit component
- **WHEN** a tag link targets an unsplit expense component and a rule includes that tag
- **THEN** the expense is counted
- **AND** the same expense is not counted for a rule that includes another tag

#### Scenario: Context on an event
- **WHEN** a context link with full reference targets an event and a rule includes that context
- **THEN** the event components are counted; a trashed link leaves them out

#### Scenario: Link to a missing target
- **WHEN** a tag link targets a component id that is not in the ledger
- **THEN** evaluation fails with a missing reference

#### Scenario: Unclassified refund
- **WHEN** an expense 100 in category Food and a refund 20 without classification meet an include rule for Food
- **THEN** spending is 100 and the period lists an "unclassified refund" gap

### Requirement: Budget gap attribution
Every budget gap text SHALL end with the id of the period it concerns. Each budget period result SHALL list its own gaps and expose completeness. The result gap list SHALL be the ordered union of all period gaps. A period with an unconverted expense MUST report itself incomplete, and a period without a gap MUST report complete. A repeated gap in one period SHALL appear once.

#### Scenario: One period lacks a rate
- **WHEN** an expense of 10 EUR without a rate falls in the first of two periods
- **THEN** the first period lists a "budget FX EUR" gap ending with its id and reports incomplete
- **AND** the second period lists no gap and reports complete

### Requirement: Trashed budget periods have no effect
Overlap validation of budget periods SHALL consider only periods that have financial effect. Identity, space, budget and currency checks SHALL still apply to every supplied period. A trashed period MUST NOT make evaluation fail and MUST NOT appear in the result.

#### Scenario: Trashed period overlaps its replacement
- **WHEN** a trashed period 1 to 10 and an active period 5 to 14 are supplied for one budget
- **THEN** evaluation returns one result for the active period

#### Scenario: Active periods overlap
- **WHEN** two active periods overlap
- **THEN** evaluation fails as an invalid value

### Requirement: Budget mode inputs
An expense-limit budget MUST NOT accept cash funding. A cash-assignment budget MUST NOT accept a period limit or a rollover other than none. A mismatched input SHALL be rejected as an invalid value, not ignored. In cash-assignment mode a period carry SHALL be zero.

#### Scenario: Limit in cash mode
- **WHEN** a cash-assignment period has a limit 100
- **THEN** evaluation fails as an invalid value

#### Scenario: Funding in expense mode
- **WHEN** cash funding is supplied for a period of an expense-limit budget
- **THEN** evaluation fails as an invalid value

#### Scenario: Rollover in cash mode
- **WHEN** a cash-assignment period asks for signed rollover
- **THEN** evaluation fails as an invalid value

### Requirement: Budget closed basis linkage
A closed basis SHALL be accepted only for a period that has a closed snapshot reference. A period with a closed snapshot and no closed basis SHALL list a gap and expose no closed spending or divergence. A closed basis for a period without a snapshot reference MUST be rejected.

#### Scenario: Snapshot without basis
- **WHEN** a period has a closed snapshot and the retained basis has no entry for it
- **THEN** the period lists a "budget closed basis missing" gap and its closed spending is unknown

#### Scenario: Basis without snapshot
- **WHEN** a retained closed basis names a period without a closed snapshot
- **THEN** evaluation fails as an invalid value

### Requirement: Cash assignment funding attribution
An allocation of the budget target SHALL count for a cash-assignment period when its period lies inside the budget period dates, or when it has no period and the budget period contains the cutoff. An allocation whose period does not overlap the budget period MUST be ignored. An allocation whose period overlaps but is not contained in the budget period, and a period-less allocation for a period that does not contain the cutoff, SHALL raise a "budget funding period" gap and make capacity unknown. A reassignment of allocated money to a debt-repayment target SHALL stay in the capacity, so spending and capacity count a card purchase once. Remaining SHALL still subtract the reassigned amount. A funding gap that does not concern the target allocations, such as a missing balance of an unrelated account unit, MUST NOT block the budget. A missing outstanding entry SHALL raise its own "budget funding outstanding" gap.

#### Scenario: Allocation spans two periods
- **WHEN** an allocation of 100 is dated 1 to 20 and the budget periods are 1 to 10 and 11 to 20
- **THEN** both periods list a "budget funding period" gap and report no capacity

#### Scenario: Allocation inside the period
- **WHEN** an allocation of 100 is dated 3 to 5 and the budget period is 1 to 10
- **THEN** capacity is 100

#### Scenario: Allocation outside the period
- **WHEN** an allocation is dated 11 to 20 and the budget period is 1 to 10
- **THEN** the allocation adds nothing and no funding-period gap is raised

#### Scenario: Card purchase reassigned to the reserve
- **WHEN** an allocation of 100 reassigns 40 to a debt-repayment target for a card purchase of 40 counted as spending
- **THEN** capacity is 100, spending is 40, remaining is 60 and the ratio is 40 over 100

#### Scenario: Unrelated balance gap
- **WHEN** another account unit has no anchored balance and the target allocations are sourced elsewhere
- **THEN** capacity and remaining are still known

### Requirement: Rollover from unfinished periods
Carry that comes from a period whose end is after the cutoff SHALL be provisional. The receiving period SHALL list a "budget carry provisional" gap, and the provisional state SHALL pass on to every later period that receives carry derived from it. The carry value SHALL still apply to capacity. A period that ended on or before the cutoff MUST NOT produce provisional carry. Rollover mode none MUST NOT produce provisional carry.

#### Scenario: Carry from the current period
- **WHEN** a period of days 1 to 10 under positive-only rollover has remaining 40 at cutoff day 3, and the next period starts at day 11
- **THEN** the next period capacity includes the carry 40 and lists a "budget carry provisional" gap

#### Scenario: Carry from an ended period
- **WHEN** the cutoff is day 10 or later
- **THEN** the next period lists no provisional carry gap

### Requirement: Threshold against exhausted capacity
A period SHALL expose capacity exhaustion when the stated capacity is positive, the effective capacity after carry is not positive, the spending is known and spending is positive. A threshold check on an exhausted period SHALL report that the threshold is reached. The ratio SHALL stay unknown in that case, and a zero stated capacity MUST stay unavailable.

#### Scenario: Deficit carry removes the capacity
- **WHEN** the limit is 100, the signed carry is -150 and spending is 30
- **THEN** the ratio is unknown and any non-negative threshold is reached

#### Scenario: Zero stated capacity
- **WHEN** the limit is 0 and spending is 30
- **THEN** the threshold check is unavailable

### Requirement: Budget period expansion at calendar limits
Budget period expansion SHALL return every period that intersects the window, including a final period whose next boundary lies after the last supported date. The end of such a period SHALL be 9999-12-31, and no later period SHALL be produced. An anchor at the first supported date SHALL expand normally.

#### Scenario: Window in the last supported month
- **WHEN** a monthly cycle anchored at 2026-01-01 is expanded for 9999-12-01 to 9999-12-31
- **THEN** one period 9999-12-01 to 9999-12-31 is returned

#### Scenario: Cycle larger than the calendar
- **WHEN** a cycle of 9000 years anchored at 2026-01-01 is expanded for 2026-01-01 to 2030-01-01
- **THEN** one period 2026-01-01 to 9999-12-31 is returned

### Requirement: Budget input capture
The calculation context of a budget result SHALL capture every input that changes the result: the date basis, the category descendant flag, tag links, context links, closed bases and the cash funding target of each period. Two evaluations that differ in one of these inputs MUST NOT share the same captured inputs.

#### Scenario: Different tag links
- **WHEN** the same budget is evaluated with two different tag link sets
- **THEN** the captured inputs of the two results differ

#### Scenario: Different closed basis
- **WHEN** the same period is evaluated with closed bases 110 and 120
- **THEN** the captured inputs of the two results differ

### Requirement: Card reserve read lifecycle
Card reserve validation SHALL apply binding and link uniqueness and binding resolution only to records that have financial effect. A trashed binding or link MUST NOT make other cards fail and MUST NOT block a new binding of the same card or target. Space scope SHALL still be checked for trashed records. Validation of an existing link SHALL NOT reject an actual dated after the read cutoff. A new request SHALL still require its actual to be dated on or before the cutoff.

#### Scenario: Trashed binding of another card
- **WHEN** one binding is trashed and a second card has an effective binding
- **THEN** accepting a request for the second card succeeds

#### Scenario: Rebinding after trash
- **WHEN** a trashed binding exists for a card and a new binding for the same card is supplied
- **THEN** validation passes

#### Scenario: Link dated after the cutoff
- **WHEN** an existing link points to an actual dated after the read cutoff
- **THEN** the summary succeeds
- **AND** a new request for that actual fails with a missing reference

### Requirement: Card purchase source
The source allocation of a card purchase reassignment MUST NOT target a debt-repayment target. A read whose existing purchase link has such a source SHALL be rejected as a conflict.

#### Scenario: Another card's reserve as source
- **WHEN** a purchase request names an allocation of a second card's repayment reserve
- **THEN** acceptance fails as an invalid value

### Requirement: Card actual joint cap
A card purchase reserve and direct consumed funding of the same actual component MUST NOT together exceed the component amount.

#### Scenario: Reserve plus consumption
- **WHEN** a card purchase of 40 has a consumed funding use of 30 and a reserve request of 20 is made
- **THEN** acceptance fails with an out-of-range coverage error
- **AND** a reserve request of 10 is accepted

### Requirement: Card payment credited part
A same-currency card payment SHALL take the credit to the card from the requested component. A credit that belongs to another principal component of the event MUST be rejected. A foreign-currency payment SHALL be accepted only when the event holds exactly one outgoing principal component, so the credited part is unambiguous.

#### Scenario: Two payments in one event
- **WHEN** one event pays card 1 and card 2 with equal amounts in separate principal components and the request uses the card 1 payment with the card 2 binding
- **THEN** acceptance fails as an invalid value

#### Scenario: Ambiguous foreign payments
- **WHEN** an event holds two outgoing principal components that convert to the same card credit
- **THEN** acceptance of a foreign payment fails as an invalid value

### Requirement: Card reserve summary
The card summary SHALL convert the reserve of the card target with the read's reporting rates. An allocation that cannot be converted SHALL be listed as a "card-reserve-rate" gap, and unreserved debt SHALL then be unknown. The summary MUST NOT throw for an unconvertible allocation. A zero card debt SHALL give an exact zero unreserved debt without a rate. The summary field for the funding shortage SHALL be named as the shortage of the whole funding read. Funding gaps SHALL use stable codes "funding-balance" and "funding-conversion" in sorted order.

#### Scenario: Estimate rate and reporting currency differ
- **WHEN** a 40 EUR allocation has an EUR to GBP estimate rate and the reporting currency is USD with an EUR to USD rate
- **THEN** the reserve is the USD value of 40 EUR

#### Scenario: No rate for the allocation
- **WHEN** a 40 EUR allocation has no rate to the reporting currency
- **THEN** the summary lists a "card-reserve-rate" gap and its unreserved debt is unknown

#### Scenario: Zero foreign debt
- **WHEN** the card balance is 0 EUR and no EUR rate exists
- **THEN** unreserved debt is an exact zero in the reporting currency and no "card-debt-rate" gap is listed

### Requirement: Card funding capture
The captured context of a card read SHALL include the target and period of each allocation, the kind and allocation of each funding use, and each consumption conversion, as named values. It SHALL capture the events of the read in one pass.

#### Scenario: Different use kind
- **WHEN** two reads hold uses with equal ids, revisions and amounts but different kinds
- **THEN** their captured contexts differ

### Requirement: Cost pricing consistency
A cost pricing value SHALL NOT hold a quantity without a unit price and SHALL NOT hold a unit price together with a non-empty estimate range. A unit price without a quantity SHALL mean quantity one. The unit price path SHALL give equal low, target and high values of quantity times unit price.

#### Scenario: Quantity without a price
- **WHEN** a pricing value has quantity 3 and no unit price
- **THEN** creation fails as an invalid value

#### Scenario: Price and estimate together
- **WHEN** a pricing value has a unit price 10 and an estimate target 12
- **THEN** creation fails as an invalid value

#### Scenario: Unit price total
- **WHEN** a component has quantity 3 and unit price 10
- **THEN** its low, target and high values are all 30

### Requirement: Cost hierarchy lifecycle
Cost hierarchy validation SHALL start chains only from components that have financial effect. A trashed component MUST NOT make validation fail, including when its parent is not supplied. Cycles, missing parents of effective components and variant or space mismatches SHALL still fail. Validation SHALL visit each component once.

#### Scenario: Trashed component with a missing parent
- **WHEN** a trashed component names a parent that is not supplied
- **THEN** hierarchy validation passes

#### Scenario: Effective component with a missing parent
- **WHEN** an effective component names a parent that is not supplied
- **THEN** hierarchy validation fails with a missing reference

#### Scenario: Long chain
- **WHEN** 10000 components form one linear chain
- **THEN** validation passes
