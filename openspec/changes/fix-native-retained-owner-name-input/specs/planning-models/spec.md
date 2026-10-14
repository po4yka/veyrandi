## ADDED Requirements

### Requirement: Retained owner names remain private until deliberate replacement
Native Budget, cash budget, Goal and Debt owner editors SHALL preserve the exact accepted or retained raw name while showing no original saved name in hidden mode. Only a newly typed replacement in the currently focused name field SHALL be displayed. Focus alone SHALL NOT reveal, erase or append to the original. Blur, hiding, review and a changed source value SHALL remask the field without losing raw input or changing financial identity.

#### Scenario: Opening a hidden owner Edit preserves the original
- **WHEN** an accepted owner's saved name contains financial text and Edit opens with amounts hidden
- **THEN** the field's visible and accessible value is empty
- **AND** focus alone leaves the original raw name intact and hidden

#### Scenario: Explicit replacement is temporary visible input
- **WHEN** the person types a replacement in the focused hidden name field
- **THEN** the replacement becomes the raw draft name and is visible only in that active field
- **AND** keyboard Done or review masks it again without dropping the draft value
- **AND** a programmatic source-name change cannot reuse prior typed permission

#### Scenario: Discard keeps accepted owner and cash
- **WHEN** the person discards a hidden Edit after typing a replacement
- **THEN** the accepted original name and financial balance remain unchanged after relaunch
- **AND** no replacement owner or accepted financial command is created
