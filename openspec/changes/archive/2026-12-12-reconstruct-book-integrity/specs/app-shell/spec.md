## ADDED Requirements

### Requirement: Consistent analytics publication
Analytics SHALL publish totals with their corresponding selection. Independent secondary failures SHALL preserve usable spending totals.

#### Scenario: Exclude history
- **WHEN** imported records are excluded during a refresh
- **THEN** no prior total is labelled as excluding history and only a matching result can replace it

#### Scenario: Secondary failure
- **WHEN** the places calculation fails for a valid spending period
- **THEN** the spending total remains available
