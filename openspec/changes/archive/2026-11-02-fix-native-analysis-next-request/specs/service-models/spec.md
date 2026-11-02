## ADDED Requirements

### Requirement: Explicit next request preserves completed history
After a request finishes, native UI SHALL offer an explicit new request. This action SHALL clear transient review, delivery, failure and consent and SHALL preserve original history. It SHALL NOT dispatch a model or repeat an accepted request. It SHALL reject a reset while loading or generating.

#### Scenario: Request again after a completed summary
- **WHEN** a person chooses a new request after a saved summary
- **THEN** account context is available with fresh affirmative consent required, original history remains, and no model dispatch occurs until a separately reviewed request is confirmed

#### Scenario: Generating request cannot reset
- **WHEN** a request is still loading or generating
- **THEN** the reset does not discard or replace that original attempt

#### Scenario: Final history save is unresolved
- **WHEN** a completed result has not been saved to history
- **THEN** the new-request action is unavailable and the original result remains available for history recovery
