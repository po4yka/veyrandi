## ADDED Requirements

### Requirement: Privacy-projected system surface snapshot

The host app SHALL be the only writer of one dated system surface snapshot. With the app lock on, the snapshot SHALL hold no content. With hidden mode on, it SHALL hold no amount and no financial mark, and it SHALL keep dates, counts, and names. Extensions and intents SHALL only read it.

#### Scenario: Hidden mode before the snapshot leaves the app

- **WHEN** hidden mode is on and the app writes the snapshot
- **THEN** the snapshot contains no amount, no over status, no income marker, and no chart series
- **AND** the budget days left, the upcoming item count, and the trip dates remain

#### Scenario: App lock

- **WHEN** the app lock is on
- **THEN** the snapshot state is locked and every widget shows its name, the lock symbol, and Locked with no figure

### Requirement: Lock Screen and StandBy output permission

Lock Screen accessories, StandBy, and the trip Live Activity SHALL show only days, counts, and dates unless the person chose Names and amounts in Settings. Hidden mode and the app lock SHALL take priority over that choice. Permitted financial content SHALL be marked privacy sensitive.

#### Scenario: Generic Lock Screen budget

- **WHEN** the choice is Generic and the budget has 6 days left
- **THEN** the inline accessory shows "Budget · 6 days left" with no amount

#### Scenario: Live Activity after revocation

- **WHEN** the person changes the choice to Generic during a trip
- **THEN** the next submitted Live Activity content has the title Trip, no amount, and the day count

### Requirement: Upcoming-due notification

Upcoming-due reminders SHALL be opt-in and separate from daily logging. Each SHALL use the generic title "Planned payment" and the body "Due tomorrow." unless amounts in notifications are permitted. Hidden mode SHALL remove the amount before the request is scheduled.

#### Scenario: Generic reminder

- **WHEN** reminders are on, amounts are not permitted, and Rent is due tomorrow
- **THEN** the pending request has the title "Planned payment" and the body "Due tomorrow."

### Requirement: System surface links

A system surface SHALL open its destination through a `veyrandi://open` link that holds only stable identifiers. The host app SHALL reject a malformed link, SHALL ignore a link for another space, and SHALL keep the destination behind the app lock.

#### Scenario: Malformed link

- **WHEN** the app receives a link with an unknown path or an extra query item
- **THEN** the app does not navigate
