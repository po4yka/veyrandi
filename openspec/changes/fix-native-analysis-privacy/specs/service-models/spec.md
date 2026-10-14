## ADDED Requirements

### Requirement: Native analysis identity obeys display privacy
Native account context, reviewed facts, completed results and history SHALL mask freeform account names before visible and accessible presentation when amounts are hidden. Visible presentation SHALL preserve names exactly.

#### Scenario: Financial text in an account name
- **WHEN** an account name contains an amount or direction and hidden mode is enabled
- **THEN** context and fact presentation use a neutral localized account label without exposing the original name or modifying stored facts
