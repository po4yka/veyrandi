## ADDED Requirements

### Requirement: Deterministic same-day order
Financial dates have no time of day, so Core SHALL define one order for items on the same date. In a holding, corporate actions apply first to the quantity held at the start of the day, then movements apply with increases (acquisition, transfer in) before decreases (disposal, transfer out). In a cost history, buys apply before sells. Record ID MUST be only the last tiebreak inside one group. More than one quantity-changing corporate action (split, conversion or quantity adjustment) for one position on one date MUST fail, because their order changes the result.

#### Scenario: Same-day buy and sell in either ID order
- **WHEN** a position with quantity 0 has an acquisition of 5 and a disposal of 5 on one date
- **THEN** the holding quantity is 0 for both ID orders of the two movements and no oversale fails

#### Scenario: Same-day sell sorts before buy in cost history
- **WHEN** a sell trade of 2 and a buy trade of 3 with lots are dated the same day and the sell ID sorts first
- **THEN** the history succeeds and the sell draws from the lot of the same-day buy

#### Scenario: Action before movement
- **WHEN** a position holds 2 and a 2-for-1 split and an acquisition of 3 share one date
- **THEN** the holding quantity is 7

#### Scenario: Two quantity-changing actions on one date
- **WHEN** a split and a quantity adjustment for one position share one date
- **THEN** evaluation fails as an invalid value and returns no quantity

### Requirement: Position-bound corporate actions and per-unit distributions
A quantity adjustment SHALL name the one position it changes, and a holding or cost history MUST ignore a quantity adjustment for another position. Splits and conversions apply a ratio to every position of the asset. A distribution SHALL be an amount per unit. A holding SHALL report each distribution as a dated exact value equal to the quantity held at the start of that day times ownership times the per-unit amount, and MUST report none when that quantity is zero.

#### Scenario: Two positions of one asset
- **WHEN** positions A and B hold 5 units each and a quantity adjustment names A and decreases 1
- **THEN** A holds 4 and B holds 5

#### Scenario: Distribution scaled by quantity and ownership
- **WHEN** a position with quantity 10 and ownership 0.5 meets a distribution of 0.40 per unit
- **THEN** the holding reports one dated distribution of 2

#### Scenario: Zero quantity and same-day acquisition
- **WHEN** a distribution falls on a date when the position holds 0 at the start of the day and an acquisition of 5 happens that day
- **THEN** the holding reports no distribution

### Requirement: Holding basis through movements
A holding SHALL accept a supplied movement cost only as a non-negative money amount in the single cost currency of the position, and MUST fail with a currency mismatch or invalid value otherwise. A disposal or transfer out that brings the quantity to zero SHALL remove the whole basis and MUST NOT report a missing-cost gap. A supplied cost that differs from the known basis at that point MUST fail. When a decrease has no supplied cost, a position with the average policy SHALL reduce its known basis pro rata. Under another policy the basis stays unknown with a gap, because lot data is not part of the holding. A holding SHALL report its basis at the evaluation date as the current basis.

#### Scenario: Full disposal
- **WHEN** a position with quantity 4 and basis 100 has a disposal of 4 and no supplied cost
- **THEN** the quantity is 0, the current basis is 0 and there is no gap

#### Scenario: Full disposal with a different cost
- **WHEN** the same disposal supplies cost 60
- **THEN** evaluation fails as an invalid value

#### Scenario: Average policy without supplied cost
- **WHEN** a position with the average policy, quantity 4 and basis 100 has a disposal of 1 and no supplied cost
- **THEN** the current basis is 75

#### Scenario: FIFO policy without supplied cost
- **WHEN** a position with the FIFO policy, quantity 4 and basis 100 has a disposal of 1 and no supplied cost
- **THEN** the current basis is unknown and the gap "movement cost not supplied" is reported

#### Scenario: Cost of another currency or unit
- **WHEN** a movement cost is in EUR for a position with USD basis, or has a scalar unit
- **THEN** evaluation fails and returns no holding

### Requirement: Quantity adjustment basis treatment
A quantity adjustment decrease SHALL use an explicit basis treatment (preserve, fraction, replacement or unknown). A missing treatment MUST leave the basis unknown with the gap "unknown adjustment basis". A quantity adjustment increase SHALL add its supplied cost to the known basis, and on an empty position it SHALL adopt that cost as the basis. A movement MUST be an acquisition, disposal, transfer in or transfer out; a quantity change from a corporate event uses a quantity adjustment action.

#### Scenario: Reverse split as adjustment
- **WHEN** a position with quantity 9 and basis 90 has a quantity adjustment decrease of 6 with the preserve treatment
- **THEN** the quantity is 3 and the current basis is 90

#### Scenario: Decrease without treatment
- **WHEN** the same adjustment has no basis treatment
- **THEN** the quantity is 3, the current basis is unknown and the gap "unknown adjustment basis" is reported

#### Scenario: Increase on an empty position
- **WHEN** a position with quantity 0 and unknown basis has a quantity adjustment increase of 2 with cost 30
- **THEN** the quantity is 2 and the current basis is 30

### Requirement: Exact corporate action ratios
A split or conversion ratio SHALL be an exact decimal, and the resulting quantity MUST be exactly representable or the evaluation fails with a precision loss. A reverse split whose ratio is not a finite decimal SHALL be recorded as a quantity adjustment with an explicit basis treatment.

#### Scenario: Ratio that cannot be exact
- **WHEN** a position with quantity 9 meets a split with ratio 0.33333333333333333333333333333333333333 (38 digits)
- **THEN** evaluation fails with a precision loss and returns no rounded quantity

#### Scenario: Terminating ratio
- **WHEN** a position with quantity 3 meets a split with ratio 0.5
- **THEN** the quantity is 1.5 and total basis is unchanged

### Requirement: Validated holding side inputs
Each supplied movement cost, adjustment cost and basis treatment of a holding input MUST match an effective record of the right kind in the same input: a movement for a movement cost, a quantity adjustment increase of the same position for an adjustment cost, and a conversion or a quantity adjustment decrease of the same position for a basis treatment. A key that matches none MUST fail as an invalid value. The supplied values SHALL be part of the captured input evidence. Owner and date checks of movements SHALL apply only to movements with financial effect, so a trashed stray movement does not fail an evaluation.

#### Scenario: Mis-keyed movement cost
- **WHEN** a movement cost is keyed by an ID that is not a movement of the input
- **THEN** evaluation fails as an invalid value

#### Scenario: Changed cost changes evidence
- **WHEN** two evaluations differ only in a supplied movement cost
- **THEN** their captured inputs differ

#### Scenario: Trashed movement before the anchor
- **WHEN** a trashed movement is dated before the position anchor
- **THEN** the holding evaluation succeeds and ignores it

### Requirement: Asset quantity precision
An asset definition SHALL state a quantity precision from 0 through 38 decimal places. A holding input SHALL carry the definition of its position asset. The opening quantity, every movement quantity, every quantity adjustment amount and the final quantity MUST have no more decimal places than that precision, otherwise evaluation fails as out of range. The final quantity is checked only when no conversion changed the asset, because the target asset definition is not part of the input.

#### Scenario: Whole-unit asset
- **WHEN** an asset with precision 0 receives an acquisition of 0.5
- **THEN** evaluation fails as out of range

#### Scenario: Fractional asset
- **WHEN** an asset with precision 2 receives an acquisition of 0.25
- **THEN** the holding quantity includes 0.25

#### Scenario: Split result below the precision
- **WHEN** a position of 3 units with precision 0 meets a split with ratio 1.5
- **THEN** evaluation fails as out of range because the result 4.5 has one decimal place

#### Scenario: Precision above the limit
- **WHEN** an asset definition states precision 39
- **THEN** creation fails as out of range

### Requirement: Validated cash links and reconciliation
When a movement states a cash event, the holding input SHALL contain that event, the event MUST have financial effect and the date of the movement, and its cash movements MUST point outward for an acquisition and inward for a disposal. A transfer MUST NOT state a cash event. When a position states an account, the principal and fee cash movements of its trades and movements MUST belong to that account, found through supplied account units. A reconciliation check SHALL fail with a conflict when a holding and a cost history of the same position at the same date report different quantities.

#### Scenario: Missing cash event
- **WHEN** an acquisition states a cash event that is not in the input
- **THEN** evaluation fails with a missing reference

#### Scenario: Cash on another account
- **WHEN** a position states account A and the principal cash movement of its buy trade belongs to account B
- **THEN** the cost history fails as an invalid value

#### Scenario: Holding and history disagree
- **WHEN** the holding quantity is 3 and the cost history inventory quantity is 2 at the same date
- **THEN** the reconciliation fails with a conflict

### Requirement: Captured account movements
The retained input evidence of an event calculation SHALL include each account movement of the event with its revision and amount, because those movements decide settlement and trade checks.

#### Scenario: Movement revision changes evidence
- **WHEN** an account movement of an event changes revision or amount
- **THEN** the captured inputs of the calculation differ

### Requirement: Cost history record validity
A cost history SHALL use one inventory currency, taken from effective lots, effective trades and the position cost, independent of array order and ignoring trashed records. Records with more than one currency MUST fail with a currency mismatch. A cutoff before the position anchor MUST fail as out of range. Acquisition, trade cash and disposal checks SHALL apply only to records dated on or before the cutoff. An effective lot linked to a trashed buy trade MUST fail as an invalid value. When any lot of a buy trade has a known cost, the sum of known costs MUST NOT exceed gross plus fees, and it MUST equal that total when all lot costs are known. At the anchor, known opening lot costs MUST NOT exceed a known position cost and, when all are known, MUST equal it. Several actual disposal rows for one lot and trade SHALL be summed before they are compared with the policy allocation.

#### Scenario: Trashed lot in another currency
- **WHEN** a trashed EUR lot is listed before live USD lots
- **THEN** the history succeeds in USD for any order of the lots

#### Scenario: Live lots in two currencies
- **WHEN** two effective lots have costs in USD and EUR
- **THEN** the history fails with a currency mismatch

#### Scenario: Future incomplete trade
- **WHEN** a buy trade dated after the cutoff has no lots
- **THEN** an evaluation at the earlier cutoff succeeds

#### Scenario: Cutoff before the anchor
- **WHEN** the cutoff precedes the position anchor
- **THEN** the history fails as out of range, not as a conflict

#### Scenario: Lot of a trashed trade
- **WHEN** an active post-anchor lot is linked to a trashed buy trade
- **THEN** the history fails as an invalid value and does not drop the lot

#### Scenario: Known costs above trade cost
- **WHEN** a buy trade has gross 100 and fee 1, and its two lots have costs 70 and 40 and an unknown cost
- **THEN** the history fails as an invalid value
- **AND** known costs 50 and 20 plus an unknown cost pass and report the gap "unknown retained cost basis"

#### Scenario: Opening cost mismatch
- **WHEN** a position with quantity 3 and cost 100 has an opening lot of quantity 3 with cost 250
- **THEN** the history fails as an invalid value

#### Scenario: Split actual disposal rows
- **WHEN** two actual disposal rows of 2 and 3 name one lot for one FIFO sale of 5
- **THEN** the history succeeds with one allocation of 5

### Requirement: Cost history corporate action chain
Every effective corporate action dated on or before the cutoff MUST lie on the conversion chain that starts at the initial asset of the cost history, otherwise the history fails as an invalid value. A conversion or quantity adjustment applied while the inventory holds no positive quantity SHALL be skipped, and a conversion SHALL still move the tracked asset. A quantity adjustment for another position MUST be ignored. Reviewed replacement lots MUST have an acquisition date on or before the action date, and a replacement lot with the ID of an original lot MUST keep its acquisition date. A reviewed lot adjustment for a split or distribution MUST fail, and so MUST an adjustment for a trashed action.

#### Scenario: Action on an unrelated asset
- **WHEN** an effective split names an asset that is not on the chain of the initial asset
- **THEN** the history fails as an invalid value

#### Scenario: Conversion before any lot
- **WHEN** a conversion from asset A to asset B is dated before any lot exists and a split of B follows after the first lot
- **THEN** the history succeeds, skips the conversion for quantity and applies the split

#### Scenario: Replacement lot with a later acquisition date
- **WHEN** a reviewed replacement lot is acquired after the action date
- **THEN** the history fails as an invalid value

#### Scenario: Reviewed lots for a split
- **WHEN** a reviewed lot adjustment names a split action
- **THEN** the history fails as an invalid value

### Requirement: One disposal per trade
A sell trade MUST NOT be disposed twice against one inventory. A disposal of a trade that the inventory evidence already contains MUST fail as an invalid value.

#### Scenario: Replay of a disposed trade
- **WHEN** the inventory returned by a disposal is used for the same sell trade again
- **THEN** the second disposal fails as an invalid value and the quantity is not removed twice

### Requirement: Average disposal with an unknown lot cost
When an unknown lot cost makes the average cost undefined, a disposal SHALL report an unknown disposed basis and an unknown realized gain. Lots that the disposal did not touch MUST keep their known cost. Lots that the disposal touched have an unknown cost.

#### Scenario: Untouched lot keeps its cost
- **WHEN** lots A (10 units, cost 100), B (5 units, unknown cost) and C (4 units, cost 40) are acquired in that order and 4 units are sold with the average policy
- **THEN** the disposed basis and realized gain are unknown
- **AND** lot C keeps cost 40 and lots A and B have unknown cost

### Requirement: Net worth identity coverage
An economic identity that resolved to a value in any of its representations MUST be part of the known total and MUST NOT be reported as missing.

#### Scenario: Resolved and unresolved representation
- **WHEN** identity "card" has a signed cash position with unknown value and a liability position of 30
- **THEN** the known total is -30
- **AND** no gap names "card"

### Requirement: Allocation coverage
A portfolio allocation SHALL return no weights and a gap when a target asset has no supplied valuation, or when the caller lists a held asset that has no price. The engine MUST NOT report such an asset as a zero-value line.

#### Scenario: Unpriced target asset
- **WHEN** targets X 0.5 and Y 0.5 are set and only X has a valuation of 100
- **THEN** the allocation has no value and a gap names the missing valuation of Y

#### Scenario: Listed unpriced holding
- **WHEN** a priced asset X has target 1 and the caller lists unpriced holding Z
- **THEN** the allocation has no value and a gap names Z

### Requirement: Zero-quantity valuation
A holding whose quantity times ownership is zero SHALL value to exactly zero in the reporting currency without a quote and without a price gap. A zero valuation retains no quote.

#### Scenario: Closed position without a quote
- **WHEN** a holding has quantity 0 and no fresh quote exists
- **THEN** the valuation is zero and complete with no gap

#### Scenario: Zero ownership
- **WHEN** a holding has quantity 5 and ownership 0
- **THEN** the valuation is zero and complete with no gap

#### Scenario: Orphan opening cost
- **WHEN** a position has quantity 0 and cost 50 and a later acquisition supplies cost 30
- **THEN** the current basis after the acquisition is 30
