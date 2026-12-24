---
paths:
  - Sources/VeyrandiApplication/Life/NativeLifeTimeReportParts.swift
  - Sources/VeyrandiUI/ReportSummary
  - Sources/VeyrandiUI/Story
---
# life-time-reports Specification

## Purpose

Show the life time of costs where a person reviews spending: the category report in the life-time unit, with the same categories and exact equivalents as in money, and one paragraph of the month review story when an earning basis is available.

## Requirements

### Requirement: Life time by category

When the display unit is life time, the category report SHALL show the same categories, period, and order of calculation as in money, and each time total SHALL add the exact signed equivalents of its included records with the dated rate, refund, and completeness rules of the life-time display.

#### Scenario: Category in the life-time unit

- **WHEN** the display unit is life time, a category total for a month is 2,400, and the earning basis is 20 for each eligible hour
- **THEN** the category shows 15 work days of life

#### Scenario: Category across a pay change

- **WHEN** two costs of EUR 120 in one category use rates of EUR 10 and EUR 20 per hour on their respective dates
- **THEN** the category shows 18 hours
- **AND** the matching month or period total includes the same 18 hours

#### Scenario: Money unit

- **WHEN** the display unit is money
- **THEN** the report shows each category total as an amount

### Requirement: Life time in the month review

When the default earning basis is available, the month review story SHALL have one paragraph that states the life time of the costs of that month. The paragraph SHALL follow the story rules: the story opens only on a person's action and it states its period. The reflection question SHALL end the same paragraph, after the life time of the month.

#### Scenario: Month paragraph

- **WHEN** the costs of the reviewed month are 4,800 and the earning basis is 20 for each eligible hour
- **THEN** the paragraph states 30 work days of life for that month and then asks whether the time was worth it

#### Scenario: Hide the month review values

- **WHEN** Hide amounts turns on while the month review shows the cost time and reflection question
- **THEN** the hidden story state removes both from the screen, layout and VoiceOver

### Requirement: Month review amounts and offers

Each amount of the month review story SHALL show "≈" when the same amount is an estimate on the other pages: a converted or a rounded value. Analytics SHALL offer the story of the previous month only when that month has records.

#### Scenario: Converted spending in the story
- **WHEN** the spent amount of the month includes a converted record
- **THEN** the story sentence, the Spent row and the busiest week show the amount with "≈"

#### Scenario: Previous month with no records
- **WHEN** the previous month has no records
- **THEN** Analytics shows the story of the current month only

