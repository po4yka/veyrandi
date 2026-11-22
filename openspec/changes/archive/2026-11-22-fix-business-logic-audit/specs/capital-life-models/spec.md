# Capital and life models delta

## ADDED Requirements

### Requirement: Recover due Capital month ends
After its first automatic snapshot, Capital SHALL save all completed missing month ends independently of the chart window.

#### Scenario: Open Capital after a long gap
- **WHEN** the last retained month end was December and Capital next runs in November
- **THEN** it prepares all completed month ends from January through October

### Requirement: Effective asset allocation target limit
Portfolio target validation SHALL apply the 100 percent bound to the assets shown in the allocation report, including assets reached by conversion.

#### Scenario: Asset converted before allocation
- **WHEN** the displayed assets have targets of 70 and 40 percent after a conversion
- **THEN** the save is refused

### Requirement: Current job receipt evidence
A job SHALL count only receipt links that still resolve to qualifying income as of the cutoff.

#### Scenario: Income becomes an expense
- **WHEN** the person corrects linked income to an expense
- **THEN** the received total excludes it and shows the link as unavailable
