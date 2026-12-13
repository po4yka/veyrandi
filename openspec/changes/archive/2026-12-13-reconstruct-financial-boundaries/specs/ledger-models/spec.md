## ADDED Requirements

### Requirement: Revision-bound projections and retries

Clients SHALL reuse the operation identity until the outcome is known and display projections from a consistent revision.

#### Scenario: Revision-bound projections and retries

- **WHEN** a save succeeds but its acknowledgement fails and the client retries
- **THEN** the book holds one operation and its balances include its effect once
