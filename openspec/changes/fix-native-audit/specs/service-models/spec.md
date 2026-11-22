## ADDED Requirements

### Requirement: Scoped system output

Widgets SHALL preserve their configured financial scope and distinguish render contexts.

#### Scenario: Scoped widget output remains correct

- **WHEN** A configured book or entity is unavailable
- **THEN** The widget says that its configured content is unavailable and does not show another scope

### Requirement: Platform session completion

Audio and location work SHALL follow the lifetime of their requests. Background sync SHALL report actual changes and refresh affected mounted data. A temporarily busy space SHALL retain its pending link.

#### Scenario: Platform session completion remains correct

- **WHEN** The person stops audio, dismisses location, or receives a system link during work
- **THEN** Work stops at the request boundary and valid pending navigation survives


## MODIFIED Requirements

### Requirement: Lock Screen and StandBy output permission

Widgets and Live Activities SHALL show generic content in all render contexts. They MAY show days, counts, and dates. They SHALL omit names, amounts, and financial marks, and SHALL provide no detailed-output preference.

#### Scenario: Generic Lock Screen budget

- **WHEN** A budget widget has 6 days left in its selected period
- **THEN** It can show the days left, and its title and accessibility label contain no budget name or amount

#### Scenario: Live Activity after revocation

- **WHEN** A named trip with a budget is in progress
- **THEN** The Live Activity shows Trip and a day count, and its payload contains no trip name or amount

### Requirement: Upcoming-due notification

Upcoming-due reminders SHALL be opt-in and separate from daily logging. Payment reminders SHALL contain the kind of event and when it occurs. They SHALL omit names and amounts, and the app SHALL remove previously delivered or pending financial notifications that carry details.

#### Scenario: Generic reminder

- **WHEN** Reminders are on and Rent is due tomorrow
- **THEN** The pending request has the title "Planned payment" and the body "Due tomorrow."
