# life-time-scenarios Specification

## Purpose

Show how long a cost delays financial independence from the person's own inputs, with each assumption next to the result, and the remaining healthy years where an approved source and a recorded method give them; say why either result is unavailable.

## Requirements

### Requirement: Financial independence delay

The app SHALL show how long a cost delays financial independence when the person has entered the yearly spending, the yearly saving, the current savings, the withdrawal rate, and the real yearly return. The target SHALL be the yearly spending divided by the withdrawal rate. The delay SHALL be the time to reach the target with the cost minus the time without it. Each scenario at or above its target SHALL have a time of zero. The result SHALL show each assumption next to it.

#### Scenario: Hide a known delay

- **WHEN** a person has a calculated delay and turns on Hide amounts
- **THEN** the purchase check and Personal facts suppress the delay and its financial inputs in both visible and spoken results

#### Scenario: One-time cost with zero real return

- **WHEN** the yearly spending is 24,000, the withdrawal rate is 4%, the current savings are 100,000, the yearly saving is 20,000, the real return is 0%, and a one-time cost is 2,000
- **THEN** the target is 600,000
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

### Requirement: Unavailable financial independence delay

The delay SHALL be unavailable with a reason when inputs are missing or nonfinite, spending or cost is negative, saving or withdrawal rate is nonpositive, real return is at or below −100%, or either scenario cannot reach its target in finite time.

#### Scenario: Invalid withdrawal rate

- **WHEN** the withdrawal rate is zero
- **THEN** the delay is unavailable because the target cannot be calculated

#### Scenario: Target reached only in the limit

- **WHEN** savings are zero, yearly saving is 20, real return is −10%, and the target is 200
- **THEN** the delay is unavailable because savings approach the target without reaching it

#### Scenario: No positive saving

- **WHEN** the yearly saving is zero
- **THEN** the delay is unavailable
- **AND** the app creates no goal contribution and no cash allocation

### Requirement: Healthy years

The app SHALL show the estimated remaining healthy years, and the life-time share against them, only when an approved source with recorded reuse terms gives healthy life years for the country, the life-table choice, and the age of the profile, or a recorded method derives them from that source. The healthy years SHALL be shown separately from the remaining life time. In every other case the healthy years SHALL be unavailable and the remaining life time SHALL still be shown.

#### Scenario: Country without an approved healthy-years source

- **WHEN** no approved source gives healthy life years for the profile country
- **THEN** the healthy years are unavailable with a stated reason
- **AND** the remaining life time and the life-time share are still shown
