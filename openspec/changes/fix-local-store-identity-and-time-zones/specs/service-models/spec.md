## ADDED Requirements

### Requirement: Daily reminder follows device time zone changes

After the device time zone changes, the app SHALL recalculate the daily logging reminder. When the saved reminder zone equals the previous device zone, the app SHALL save the new device zone and schedule the same local time of day in it. A saved zone that differs from the previous device zone is an explicit choice and SHALL stay. A non-canonical zone SHALL be rejected.

#### Scenario: Reminder follows the device

- **WHEN** a reminder at 21:15 is saved in Europe/Berlin and the device zone changes from Europe/Berlin to Asia/Tokyo
- **THEN** the saved zone becomes Asia/Tokyo with the same time and language
- **AND** the pending reminder is at 21:15 in Asia/Tokyo

#### Scenario: Explicit zone stays

- **WHEN** a reminder is saved in Asia/Tbilisi and the device zone changes from Europe/Berlin to Asia/Tokyo
- **THEN** the saved preferences and the pending reminder do not change

#### Scenario: Legacy abbreviation

- **WHEN** the new device zone is EST
- **THEN** the change is rejected and the saved preferences do not change
