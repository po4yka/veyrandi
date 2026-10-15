## ADDED Requirements

### Requirement: Retained manual-price reviews recover only from their exact source
After failed Save and restart, a manual-price review SHALL reconstruct original and proposed quote facts only from a read whose full trusted basis matches the retained review. It SHALL preserve the retained command, operation identity, digest and preparation time. Changed authority/generation, compound or mixed owner payloads and unsupported source changes SHALL reject reconstruction instead of substituting current facts. Accepted receipt reconciliation SHALL remain a separate outcome.

#### Scenario: Failed price correction is reopened
- **GIVEN** a selected EUR 20 quote correction to EUR 25 is retained and its real ledger save fails
- **WHEN** the ledger and review stores reopen without accepted financial changes
- **THEN** recovery shows the exact original EUR 20, proposed EUR 25, source dates/origins/selection and original command identity from the same full basis
- **AND** identical execution accepts the quote once without changing cash, holding quantity or cost

#### Scenario: Source authority or intent changed
- **WHEN** a retained price review is paired with changed store, principal, access or generation, or a compound/mixed owner command
- **THEN** reconstruction is unavailable and cannot grant fresh execution authority or claim current data as the original review
