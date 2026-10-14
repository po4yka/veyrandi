## ADDED Requirements

### Requirement: History details have one financial facts section
Native history details SHALL render one financial facts section without a separate marker-only row. The retained detail identifier SHALL identify the actual delivery header without overriding child identifiers.

#### Scenario: Open a retained summary
- **WHEN** a saved account summary is opened from history
- **THEN** Account facts appears once as the section header and the existing detail route remains testable
