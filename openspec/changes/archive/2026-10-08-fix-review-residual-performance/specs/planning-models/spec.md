## ADDED Requirements

### Requirement: Bounded card funding validation

Card funding validation, the funding evaluation that it relies on, and the acceptance of a card request SHALL look up allocations, uses, bindings, account units, accounts, reserve targets and reassignment records in indexes built once per read. Their cost SHALL grow linearly with the number of links, allocations and uses, and the results MUST equal the results of a per-link search.

#### Scenario: Card with many links

- **WHEN** a card has 300 purchases that each moved 10 from an envelope to the card reserve and 100 repayments that each consumed 10 of a reserve allocation
- **THEN** the card summary completes within the test time limit
- **AND** the reserve is 3000, the unreserved debt is 2000 and the assigned amount is 6000
- **AND** accepting one more purchase keeps all 400 links and adds one

### Requirement: Bounded budget category selection

A budget evaluation SHALL build its category lookup once and SHALL read the categories of a split in time that depends on the depth of its category, not on the number of events. A rule that names a category SHALL select the events of that category and, unless the selection turns descendants off, of every descendant category.

#### Scenario: Category rules over many events

- **WHEN** a budget reads 2000 events that are spread over 200 leaf categories under two roots, and a rule names the first root
- **THEN** the period spending is 1000
- **AND** a rule that names the first child of that root selects 100
- **AND** the same rule with descendants turned off selects nothing
