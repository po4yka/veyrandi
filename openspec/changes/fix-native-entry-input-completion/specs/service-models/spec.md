## ADDED Requirements

### Requirement: Native manual numeric input completion
The native manual record form SHALL provide one enabled and hittable Done action while numeric input has focus. One normal activation SHALL dismiss the keyboard and retain exact raw input without saving. Keyboard presentation SHALL NOT block the form's input-completion action. Locale validation, hidden amounts and explicit draft decisions SHALL remain enforced.

#### Scenario: Incomplete amount and explicit discard
- **WHEN** a user types the incomplete amount `12.` in English and activates Done
- **THEN** the keyboard closes and the exact raw amount remains `12.`
- **AND** Save remains unavailable and Keep editing preserves the form
- **AND** only explicit Discard removes the unfinished draft without creating a record

#### Scenario: Localized and protected input
- **WHEN** a user edits a localized amount or rate and completes input
- **THEN** the existing locale rules determine validity and precision
- **AND** hidden mode conceals retained input again after focus leaves the field

#### Scenario: Valid entry
- **WHEN** a user completes valid numeric input then saves or pauses the entry
- **THEN** the existing save, draft and correction commands retain their exact values and single-write behavior
