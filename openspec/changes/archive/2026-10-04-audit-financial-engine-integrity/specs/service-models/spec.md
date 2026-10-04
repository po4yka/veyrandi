## ADDED Requirements

### Requirement: Complete current archive record families
The current archive manifest SHALL classify every implemented domain record family, including accepted calculation links and forecast assumptions. Restore review SHALL accept correctly declared implemented records and reject a record declared in the wrong family.

#### Scenario: New planning and life record inventory
- **WHEN** an archive includes card reserve bindings and links, subscription actual links, forecast assumptions, component fulfilment, plan deposit settlements and bill settlements with correct families
- **THEN** restore coverage validates each implemented record without an unknown-family error.
