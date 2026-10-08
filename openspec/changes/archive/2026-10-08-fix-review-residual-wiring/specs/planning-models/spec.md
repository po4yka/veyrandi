## ADDED Requirements

### Requirement: Plan cost estimate revisions and expiry
A plan cost input SHALL accept estimate revisions. Each revision MUST belong to the input space and MUST name a component of the input. A revision with financial effect for a component priced by a unit price MUST be rejected with an invalid value. The effective revision of a component is the revision with financial effect, observed before the end of the cutoff day in UTC, that has the latest observation time. Equal observation times SHALL select the higher record revision, then the lower revision ID. The effective revision replaces the estimate range of its component. When the expiry time of the effective revision is earlier than the start of the cutoff day in UTC, the result SHALL list the gap "expired estimate" followed by the component ID, with the cost kind of the component, and SHALL keep the values. A trashed revision, a revision observed after the cutoff day and a component without revision MUST NOT change the result. Each revision SHALL be a captured input with its observation time, expiry time and range.

#### Scenario: Effective revision prices the component
- **WHEN** a component has the estimate target 100 and two revisions observed on different days with targets 120 and 150
- **THEN** the target of the component is 150, the target of the later revision

#### Scenario: Expired revision
- **WHEN** the effective revision expired the day before the cutoff day
- **THEN** the values use the revision range and the result lists "expired estimate" with the component ID

#### Scenario: Expiry on the cutoff day
- **WHEN** the effective revision expires during the cutoff day
- **THEN** the result lists no expired estimate gap

#### Scenario: Revision of a unit-priced component
- **WHEN** an active revision names a component priced by a unit price
- **THEN** the evaluation fails with an invalid value

#### Scenario: Trashed or future revision
- **WHEN** the only revision is trashed, or observed after the cutoff day
- **THEN** the component keeps its own estimate range and the result lists no expiry gap for it

## MODIFIED Requirements

### Requirement: Rollover from unfinished periods
Carry that comes from a period whose end is after the cutoff SHALL be provisional. The receiving period SHALL list a "budget carry provisional" gap that names the period the carry comes from, and the provisional state SHALL pass on to every later period that receives carry derived from it. The carry value SHALL still apply to capacity. A period that ended on or before the cutoff MUST NOT produce provisional carry. Rollover mode none MUST NOT produce provisional carry.

#### Scenario: Carry from the current period
- **WHEN** a period of days 1 to 10 under positive-only rollover has remaining 40 at cutoff day 3, and the next period starts at day 11
- **THEN** the next period capacity includes the carry 40 and lists a "budget carry provisional" gap that names the first period as the source

#### Scenario: Chain of unfinished periods
- **WHEN** three periods all end after the cutoff and each carries to the next
- **THEN** the second period names the first as the source and the third period names the second, so the two gap texts differ

#### Scenario: Carry from an ended period
- **WHEN** the cutoff is day 10 or later
- **THEN** the next period lists no provisional carry gap
