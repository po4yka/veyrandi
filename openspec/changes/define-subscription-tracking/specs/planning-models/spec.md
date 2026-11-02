# Planning models delta

## ADDED Requirements

### Requirement: Subscription decision points

Core SHALL derive the decision points of the subscriptions of a space inside a
60-day horizon from today. Decision points SHALL be ordered by decide-by date.
Ended and archived subscriptions SHALL have no decision points, and a cancelling
subscription SHALL have no renewal decision point.

#### Scenario: Monthly renewal

- **WHEN** a monthly subscription charges inside the horizon without a price change
- **THEN** its charges are listed and no decision point is derived

### Requirement: Subscription decision point kinds

A decision point SHALL be a trial that converts (decide by the trial end), a
price change of the effective terms (decide by the day before it starts), a
renewal of a subscription with four or fewer charges a year (decide by the day
before the charge), a fixed term that ends (decide by its end), or an account
expiry of the paying account of a charging subscription (decide by the expiry
date).

#### Scenario: Announced price change

- **WHEN** a monthly subscription has terms of 12.99 EUR and later terms of 15.99 EUR from 2026-11-22, and today is 2026-09-24
- **THEN** a price-change decision point with decide-by date 2026-11-21 names both amounts and an increase of 23 percent

#### Scenario: Large renewal

- **WHEN** a yearly subscription charges 99.00 EUR on 2026-11-15
- **THEN** a renewal decision point has decide-by date 2026-11-14

### Requirement: Subscription charge check

Core SHALL compare each expected slot of the first effective terms from the
start of the current month to today with accepted expense actuals that have no
active subscription link, in the same space and currency. A candidate SHALL have
the counterparty of the subscription when the subscription has one, and
otherwise the payee name of the subscription, and its financial date SHALL be
within 3 days of the nominal slot date.

#### Scenario: Subscription without a known start

- **WHEN** a subscription was added without a start date or is in a trial
- **THEN** it has no expected past slots and no check result

### Requirement: Subscription charge check results

The result SHALL be matched when one candidate has the effective amount, amount
differs when one candidate has another amount, multiple when more than one
candidate exists, waiting when no candidate exists and the window has not
passed, and not found otherwise. One actual SHALL be a candidate for one slot
only. The check SHALL NOT create a link, change a status, or count a candidate
as paid.

#### Scenario: Different amount

- **WHEN** a slot of 24.90 EUR on 2026-09-02 has one candidate of 27.90 EUR on the same day
- **THEN** the result is amount differs by 3.00 EUR more than planned and no link exists

#### Scenario: Repeated charge

- **WHEN** a slot of 12.99 EUR on 2026-09-22 has candidates on 2026-09-22 and 2026-09-23
- **THEN** the result is multiple with both dates

### Requirement: Subscription usage review

A subscription SHALL keep the last usage answer of the person, yes or no, with its date. A live subscription SHALL be due for review when it has no answer or its last yes is older than 90 days. A no SHALL include the subscription in the could-save total with its normalized yearly cost when a rate exists. An answer SHALL NOT pause, cancel, or end a subscription.

#### Scenario: Not used

- **WHEN** the person answers no for a monthly subscription of 12.99 EUR
- **THEN** the could-save total includes 155.88 EUR a year and the subscription stays active

#### Scenario: Recent yes

- **WHEN** the last yes is 72 days old
- **THEN** the subscription is not due for review

### Requirement: Subscription type and overlap

A subscription SHALL store one type from video, music, cloud storage, mobile, internet, software, learning, fitness, food, transport, insurance, and other. A service template SHALL set the type, a subscription without a template SHALL start as other, and the person SHALL be able to change it. Two or more live subscriptions of one type SHALL form an overlap, except for other and insurance.

#### Scenario: Two video services

- **WHEN** two active subscriptions have the type video
- **THEN** one overlap of type video lists both with their normalized monthly cost

#### Scenario: Two insurances

- **WHEN** two active subscriptions have the type insurance
- **THEN** no overlap is reported

### Requirement: Subscription payment exposure

Core SHALL group the charging subscriptions of a space by paying account with
their count and normalized monthly reporting amount, and SHALL count
subscriptions without a reporting rate separately instead of converting them at
an assumed rate. Subscriptions in a currency other than the reporting currency
SHALL show their original amount and the converted amount or an unavailable
rate.

#### Scenario: Missing rate

- **WHEN** a subscription charges 30.00 GEL a month and no current GEL rate exists
- **THEN** its account group counts one subscription without a current rate and its reporting total excludes it

### Requirement: Paying account expiry decision points

An account MAY have an expiry date; when it is inside the decision horizon, each
charging subscription paid from it SHALL have an account-expiry decision point.

#### Scenario: Expiring card

- **WHEN** the paying account of an active subscription expires on 2026-10-31 and today is 2026-09-24
- **THEN** the subscription has an account-expiry decision point with decide-by date 2026-10-31
