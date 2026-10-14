## ADDED Requirements
### Requirement: Native repayment review stays readable
Regular read-only repayment review values and their context SHALL meet the 4.5:1 contrast floor on the light canvas. Privacy masking and disabled confirmation controls SHALL remain unchanged.
#### Scenario: Hidden reviewed repayment
- **WHEN** a repayment is prepared with amounts hidden
- **THEN** neutral names, masked values and date remain readable while Save requires the existing deliberate confirmation
