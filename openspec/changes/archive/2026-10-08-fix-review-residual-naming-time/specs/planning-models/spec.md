## ADDED Requirements

### Requirement: Direction of ordering fields

A record field named rank SHALL order lower first: the lowest rank wins. A record field named priority SHALL order higher first: the highest priority is served first. No field SHALL use the word priority for the lower-wins direction. A classification rule and a budget rule SHALL carry a rank. A funding definition SHALL carry a priority. The documentation of each field SHALL state its direction.

#### Scenario: Budget rule field name

- **WHEN** a budget rule is built with rank 1
- **THEN** the rule exposes the value as `rank` and has no field named priority

#### Scenario: Funding definition field name

- **WHEN** a funding definition is built with priority 100
- **THEN** the definition exposes the value as `priority`, and a target with priority 100 is funded before a target with priority 0

### Requirement: Budget rule rank and lifecycle
Budget selection SHALL apply every budget rule that has financial effect. An archived rule keeps its effect; only a trashed rule is inert. Among the rules that match one component or split, the group with the lowest rank SHALL decide, the same direction as classification rules. Inside that group an exclusion wins over an inclusion and raises the review gap. When no rule matches, the slice is included unless an active inclusion rule exists. A trashed rule MUST NOT change the result.

#### Scenario: Archived rule keeps its effect
- **WHEN** the only include rule of a budget is archived and the ledger holds a matching expense 100 and an unmatched expense 40
- **THEN** spending is 100, not 140

#### Scenario: Lower rank wins
- **WHEN** an include rule with rank 1 and an exclude rule with rank 5 both match an expense 100
- **THEN** the expense is counted and no review gap is raised
- **AND** the same rules with the ranks swapped exclude the expense

#### Scenario: Equal rank conflict
- **WHEN** an include rule and an exclude rule with the same rank both match an expense
- **THEN** the expense is excluded and the period lists a "budget rule review" gap

#### Scenario: Trashed rule is inert
- **WHEN** a trashed exclude rule matches an expense 100
- **THEN** the expense is counted and no gap is raised

## REMOVED Requirements

### Requirement: Budget rule precedence and lifecycle

Reason: The requirement is replaced by "Budget rule rank and lifecycle", which names the field rank instead of priority. The behavior is the same.
