## ADDED Requirements

### Requirement: Empty Transactions results remain complete at compact accessibility height
The native Transactions empty-result presentation SHALL retain its complete localized message without font caps or shrinking. At compact vertical size class with accessibility Dynamic Type, it SHALL prioritize the text over the decorative search image. Other size contexts SHALL retain the existing image and label. Query, privacy, commands and navigation semantics SHALL remain unchanged.

#### Scenario: Compact accessibility presentation
- **WHEN** a successful Transactions query is empty and the local vertical size class is compact with an accessibility Dynamic Type size
- **THEN** the native unavailable view presents the complete existing empty-result text without its decorative magnifying-glass image
- **AND** the same strict whole-message viewport checks and bounded native reveal decide whether it is completely readable above the native tab bar
- **AND** no font cap, fixed height, language special case or clipping allowance is introduced

#### Scenario: Existing ordinary and regular-height presentation
- **WHEN** the local vertical size class is not compact or Dynamic Type is not an accessibility size
- **THEN** the existing native unavailable label and magnifying-glass image remain
- **AND** the same complete localized empty-result text is retained

#### Scenario: Rotation and query preservation
- **WHEN** the accepted Transactions root rotates or native Search closes through its existing Close action
- **THEN** only the empty-result label presentation follows the current native environment
- **AND** existing Search, keyboard, Close, root-selection, menu and query/filter assertions remain unchanged
- **AND** financial values, hidden-amount rules and nonempty or invalid-query branches do not change
