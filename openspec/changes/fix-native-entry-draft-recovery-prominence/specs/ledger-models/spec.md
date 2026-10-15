## ADDED Requirements

### Requirement: Draft recovery leads unavailable entry choices
When scoped retained drafts cannot be read, the native Add chooser SHALL present the existing error and Retry before Manual, retained draft rows and Repeat recent. The full warning and Retry SHALL be visible inside the compact chooser viewport immediately without scrolling. Existing scope context SHALL remain visible.

#### Scenario: Unreadable draft family opens compact Add
- **WHEN** a readable accepted recent record exists but the retained draft family read fails
- **THEN** the complete warning and Retry appear inside the visible chooser viewport before disabled entry choices
- **AND** Retry is hittable without scrolling and no new draft or accepted operation is created
