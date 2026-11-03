## ADDED Requirements

### Requirement: Native waiting list
The native app SHALL keep purchase waits with a fixed tier from the price, an end at the same local time in the zone of the start, optional desire ratings, and an outcome of bought, skipped, or removed. A price edit SHALL NOT shorten a wait. A decision before the end SHALL be recorded as early. Buy SHALL offer candidates and link only a confirmed one.

#### Scenario: Wait across a clock change
- **WHEN** a 240.00 EUR wait starts on 2026-10-22 at 19:30 in Europe/Berlin
- **THEN** it ends on 2026-10-29 at 19:30 local time, and a price edit to 80.00 keeps that end

### Requirement: Native purchase reviews and patterns
The native app SHALL ask "Was it worth it?" 14 days after an expense that a wait bought, at any amount, or an expense of 50 or more in a selected category. A return-by date before the purchase SHALL be refused; an open window SHALL plan a reminder two days before. Patterns SHALL show a not-worth-it rate only from five answers.

#### Scenario: Group below five answers
- **WHEN** a time band has four answered purchases
- **THEN** it shows the answer count and no rate

### Requirement: Native commitments and challenges
A stricter commitment change SHALL apply at once and a less strict change, pause, or delete SHALL apply after 48 hours unless cancelled. A challenge status SHALL be Over before Unknown before On track and SHALL create no money.

#### Scenario: Raised cap
- **WHEN** a weekly cap of 100.00 is raised to 150.00 on 2026-10-13 at 14:00
- **THEN** 100.00 stays in force until 2026-10-15 at 14:00 unless the change is cancelled

### Requirement: Native Wallet capture review
A Wallet payment from the Shortcuts action SHALL be a draft that is in no total. A repeat of the same payment SHALL be one draft. A confirmation SHALL add one expense through the entry path; a rejection SHALL change no record.

#### Scenario: Repeated trigger
- **WHEN** the same payment of 42.80 EUR at one merchant arrives twice in one minute
- **THEN** the book holds one pending draft
