## ADDED Requirements

### Requirement: Life time by category

When the display unit is life time, the category report SHALL show the same categories, period, and order of calculation as in money, and each value SHALL be the category total divided by the earning basis.

#### Scenario: Category in the life-time unit

- **WHEN** the display unit is life time, a category total for a month is 2,400, and the earning basis is 20 for each eligible hour
- **THEN** the category shows 5 days of life

#### Scenario: Money unit

- **WHEN** the display unit is money
- **THEN** the report shows each category total as an amount

### Requirement: Life time in the month review

When the default earning basis is available, the month review story SHALL have one page that states the life time of the costs of that month. The page SHALL follow the story rules: it opens only on a person's action and it states its period.

#### Scenario: Month page

- **WHEN** the costs of the reviewed month are 4,800 and the earning basis is 20 for each eligible hour
- **THEN** the page states 10 days of life for that month
