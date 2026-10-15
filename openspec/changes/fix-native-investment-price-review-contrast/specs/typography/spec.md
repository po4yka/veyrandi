## ADDED Requirements

### Requirement: Readable original and proposed investment quote facts
Native investment quote review SHALL show necessary read-only value, currency, date, source, selection and section headings at a contrast ratio of at least4.5:1 on the actual light canvas. This SHALL preserve the exact captured original/proposed quotes, selected-quote context and retained operation identity. Hidden source facts SHALL remain masked.

#### Scenario: Direct quote correction preserves readable original and proposed facts
- **WHEN** an accepted selected manual EUR20 quote is reviewed for correction to EUR25
- **THEN** exact original20 and proposed25 glyphs and their original currency, date, source, selection and section headings meet the regular contrast floor
- **AND** each value is measured separately from the row label
- **AND** existing financial and quote-selection assertions remain unchanged

#### Scenario: Real failed-save review remains readable after relaunch
- **WHEN** that exact correction is retained after a real save failure and opened after relaunch
- **THEN** the same original/proposed values and captured original date are displayed and readable
- **AND** confirmation resolves the original command once, without recreating the quote or its reviewed context
