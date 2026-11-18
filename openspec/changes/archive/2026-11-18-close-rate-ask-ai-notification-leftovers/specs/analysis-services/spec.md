## MODIFIED Requirements

### Requirement: Counts and periods in digits

A reply SHALL write a count or a period in digits, never in words (owner decision 2026-11-18). Application SHALL accept a number in the text only as a date in the form of the input (year-month-day), as a count that the request context bounds, or as a year or a day beside its month. Application SHALL refuse a number word in English or Russian, and each other number, as `unverifiedAmount`. The forms of `one` and `один` are also pronouns and are not number words here.

#### Scenario: Count and period in digits
- **WHEN** a reply writes "Spending rose over 3 days in 2 categories since 2026-10-01." and the context holds two categories and a period of more than three days
- **THEN** the sentence passes the check and shows as written

#### Scenario: Number word or bare number
- **WHEN** a reply writes "You spent about fifty on food.", "Это заняло три дня.", "You spent 50 on food.", "There was a 1200 charge." or "It rose by 20%."
- **THEN** the run state is refused with the failure `unverifiedAmount`

## ADDED Requirements

### Requirement: Count bounded by the request context

A count SHALL be a whole number of at most four digits before the word that it counts, in the form that agrees with the number; a Russian number MAY carry its ending. Application SHALL refuse a count above the bound of its word: for a record, a payment or a charge, the records, subscriptions and planned payments of the context; for a category, an account, a subscription, a budget or a plan, those items of the context; for a period, the span of the context dates.

#### Scenario: Amount before a count word
- **WHEN** a reply writes "There were 1200 charges." or "It took 900 days." and the context holds two records and a period of two months
- **THEN** the run state is refused with the failure `unverifiedAmount`

#### Scenario: Part of a count
- **WHEN** a reply writes "Rose in 9 of 5 categories." or "You spent 1500 of 2026 on rent."
- **THEN** the run state is refused with the failure `unverifiedAmount`

#### Scenario: Russian number ending
- **WHEN** a reply writes "Рост в течение 3-х дней с 1-го сентября." and the context holds a period of more than three days
- **THEN** the sentence passes the check and shows as written

### Requirement: Year and day beside a month in digits

Application SHALL accept a year of four digits inside the years of the dates of the request context, when a word for a year follows it, or when no counted word follows it and a word that leads to a year ("in", "since", "в", a month name) stands before it. Application SHALL accept a day from 1 to 31 directly before or directly after its month name.

#### Scenario: Year and day beside a month
- **WHEN** the dates of the context are in 2026 and a reply writes "Spending rose in 2026." or "It rose on September 1, 2026."
- **THEN** the sentence passes the check and shows as written

#### Scenario: Year outside the context
- **WHEN** the dates of the context are in 2026 and a reply writes "It rose in 1999.", "You spent 2026 on food." or "There were 2026 charges."
- **THEN** the run state is refused with the failure `unverifiedAmount`
