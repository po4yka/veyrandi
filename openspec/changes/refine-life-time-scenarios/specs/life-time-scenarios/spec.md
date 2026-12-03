## MODIFIED Requirements

### Requirement: Financial independence delay

The app SHALL show how long a cost delays financial independence from the yearly spending, yearly saving, current savings, withdrawal rate, and real yearly return. The target SHALL be the spending divided by the withdrawal rate. The delay SHALL be the time to the target with the cost minus the time without it; a scenario at or above its target SHALL have a time of zero. The page SHALL show each assumption with the result; the purchase check line SHALL show the two rates.

#### Scenario: Hide a known delay

- **WHEN** a person has a calculated delay and turns on Hide amounts
- **THEN** the purchase check and Personal facts suppress the delay and its financial inputs in both visible and spoken results

#### Scenario: Show amounts from the hidden page

- **WHEN** amounts are hidden and the person opens the Financial independence page
- **THEN** the page offers Show amounts
- **AND** after the person chooses it, the amounts show across the app and the page shows the inputs and the result

#### Scenario: Short purchase check line

- **WHEN** the scenario has a withdrawal rate of 4% and a real return of 0%, and a one-time price of 2,000 delays the target of 600,000
- **THEN** the purchase check line shows "37 days later" with the withdrawal rate 4% and the real return 0%
- **AND** the line shows no spending, saving, or savings amount

#### Scenario: Shares as rows under Time

- **WHEN** a profile has remaining life time and healthy years, and the purchase check shows the work time of a price
- **THEN** the share of remaining life time and the share of remaining healthy years are rows of their own under the Time row
- **AND** with Hide amounts on, neither share row shows

#### Scenario: One-time cost with zero real return

- **WHEN** the yearly spending is 24,000, the withdrawal rate is 4%, the current savings are 100,000, the yearly saving is 20,000, the real return is 0%, and a one-time cost is 2,000
- **THEN** the target is 600,000, shown with no fraction digits
- **AND** the delay is 0.1 years

#### Scenario: Cost leaves savings above the target

- **WHEN** both targets are 600,000, savings are 650,000, yearly saving is 20,000, real return is zero, and a one-time cost is 2,000
- **THEN** both times and the delay are zero

#### Scenario: Cost takes savings below the target

- **WHEN** the same person spends 60,000 once
- **THEN** the time without the cost is zero and the delay is 0.5 years

#### Scenario: Reachable target at a negative return

- **WHEN** the target is 100, yearly saving is 20, real return is −10%, and a one-time cost reduces savings from 100 to 90
- **THEN** the delay is about 0.905 years

