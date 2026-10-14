## ADDED Requirements

### Requirement: Retained run timestamps distinguish requests within one minute
Native analysis history SHALL show captured timestamps with seconds in the person's locale. It SHALL preserve the original captured instant and SHALL NOT infer request identity from a minute-only label.

#### Scenario: Two completed summaries in one minute
- **WHEN** two separately approved summaries are retained at different seconds within one minute
- **THEN** their visible and accessible history timestamps differ while their original run identities and facts remain unchanged
