## ADDED Requirements
### Requirement: Record Note uses native form focus
The record Note field SHALL participate in the form focus state so keyboard Done dismisses the keyboard while keeping the exact entered note and amount.
#### Scenario: Done after entering a note
- **WHEN** the person enters an amount and a note, then taps keyboard Done
- **THEN** the Note keyboard closes and both original values remain available for reviewed save
