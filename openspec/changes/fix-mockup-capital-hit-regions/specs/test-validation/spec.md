## ADDED Requirements

### Requirement: Independent Capital mockup snapshot targets

The Capital mockup SHALL expose every available snapshot as an independent minimum-44-point target whose hit-circle interior does not intersect another snapshot target. Each plotted mark SHALL remain inside its own target, at the original date-proportional horizontal and value-proportional vertical coordinate. Exact values, labels, routes, keyboard activation and the list equivalent SHALL remain unchanged.

#### Scenario: Russian compact history has close snapshots

- **WHEN** the existing all-history RU fixture renders in normal text in either appearance
- **THEN** the March/April, May/June and August/current target-circle interiors are disjoint
- **AND** every snapshot remains selectable through its original date command with a target diameter of at least 44 points

#### Scenario: Target placement preserves the financial plot

- **WHEN** EN/RU history renders at normal or larger text with All or the covered recent range
- **THEN** each original financial mark and exact label stays unchanged and lies inside its own target
- **AND** pointer and Enter/Space activation still open the matching snapshot

#### Scenario: Hidden and incomplete values stay private and truthful

- **WHEN** amounts are hidden or a snapshot is unavailable
- **THEN** no newly selectable financial mark appears
- **AND** original hidden, incomplete and list-equivalent behavior remains unchanged

#### Scenario: Date-axis text does not intercept dated snapshot targets

- **WHEN** a pointer is inside any snapshot hit circle, including where its date-axis text is painted above the circle
- **THEN** the dated snapshot owns that pointer location
- **AND** decorative date-axis text remains visible and accessible at its original date coordinate but does not intercept pointer input
