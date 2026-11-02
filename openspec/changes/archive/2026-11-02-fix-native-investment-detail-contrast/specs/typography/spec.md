## ADDED Requirements

### Requirement: Readable read-only investment detail facts
Native investment detail SHALL show necessary regular values and context at a contrast ratio of at least 4.5:1 on the actual light canvas. This SHALL preserve exact current quantity, ownership, original full cost basis, original currency, valuation and dates. Hidden values SHALL remain masked and action tint SHALL remain independent.

#### Scenario: Original holding and selected quote remain exact and readable
- **WHEN** the person reopens a real quantity 10 holding with 50% ownership, full position cost EUR 100 and selected unit price EUR 20
- **THEN** exact quantity 10, ownership 50%, full cost EUR 100 and owned market value EUR 100 meet the regular-text contrast floor
- **AND** the declared unit, cost currency and accepted position date are readable at the same floor
- **AND** pixel checks measure each exact value glyph independently of the row's black label
- **AND** quote correction and relaunch preserve the original holding and cash assertions
