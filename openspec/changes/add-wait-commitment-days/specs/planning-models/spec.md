## ADDED Requirements

### Requirement: Native wait commitment days
A wait commitment SHALL hold its own days from 1 to 365. The wait for a price SHALL be the larger of its tier and the days of each active wait rule that the price meets. A rule whose days are more than the tier and more than each rule that is met SHALL make the wait unavailable and name the rate when it has no rate. A shorter wait SHALL be less strict and SHALL apply after 48 hours; a longer wait SHALL be stricter and SHALL apply at once.

#### Scenario: A rule raises the tier
- **WHEN** "Wait 14 days at or above 200.00" is active and a check is 240.00
- **THEN** the wait is 14 days, the check shows "Your rule: wait 14 days at or above 200.00", and it offers "Wait 14 days"

#### Scenario: The tier stays longer
- **WHEN** "Wait 14 days at or above 200.00" is active and a check is 600.00
- **THEN** the wait is the 30-day tier and the check shows no rule line

#### Scenario: A rule that can change the wait has no rate
- **WHEN** "Wait 14 days at or above 200.00 GBP" is active, a check is 240.00 EUR, and no EUR to GBP rate exists
- **THEN** the wait is not offered and the line names the rate

#### Scenario: A rule that cannot change the wait has no rate
- **WHEN** "Wait 3 days at or above 200.00 GBP" is active, a check is 240.00 EUR, and no EUR to GBP rate exists
- **THEN** the wait is the 7-day tier

#### Scenario: A lower threshold with a shorter wait
- **WHEN** the user changes "Wait 14 days at or above 200.00" to "Wait 7 days at or above 150.00"
- **THEN** the change applies after 48 hours
