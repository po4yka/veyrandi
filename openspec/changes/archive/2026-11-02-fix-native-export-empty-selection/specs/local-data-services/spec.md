## ADDED Requirements
### Requirement: Empty native export scope stays editable
A person SHALL be able to select a local book after deselecting all export books while disclosure is permitted and the session is idle. Empty scope SHALL disable every creation command. Changing selection SHALL NOT capture or dispatch a file.
#### Scenario: The final book is deselected
- **WHEN** an idle person deselects the final book
- **THEN** the scope switch remains enabled and creation commands remain disabled
- **AND** selecting a book again enables creation without creating a file or changing financial records
