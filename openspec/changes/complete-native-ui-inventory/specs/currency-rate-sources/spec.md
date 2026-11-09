## ADDED Requirements

### Requirement: Native reporting currency and retained manual rate facts

Native Settings SHALL save one explicit person-owned reporting currency and
exact dated manual exchange-rate facts in durable local storage. A region or
language SHALL NOT choose a financial currency.

#### Scenario: Explicit reporting choice survives restart
- **WHEN** the person selects USD as the reporting currency and restarts the application
- **THEN** Settings shows USD across spaces, original account currencies remain unchanged and no source or execution authority is granted

#### Scenario: First-run reporting choice is explicit and accepted before account entry
- **WHEN** first-run copy says that the chosen currency applies to the first account and reports and the person continues
- **THEN** the reporting choice is durably accepted before the account form opens; failed preference acceptance keeps the choice for retry without creating an account
- **AND** adding another account does not change the person’s reporting currency

### Requirement: Manual rate facts use the Core basis and durable acceptance

Rate facts SHALL reuse Core ExchangeRateBasis, including exact destination units
per source unit, financial date, observation identity and manual provenance.
Selection and rate acceptance SHALL publish only after durable compare-and-swap
acceptance. They SHALL NOT rewrite accepted ledger movements or exchange bases
retained by those movements.

#### Scenario: Manual dated rate and exact conversion
- **WHEN** the person reviews and accepts 1 GEL = 0.35 EUR for 14 October 2026
- **THEN** restart restores the exact manual fact and identity, and a report using that dated basis converts 100 GEL to 35 EUR without a network request

#### Scenario: Missing conversion remains incomplete
- **WHEN** a report needs a conversion for which no eligible dated fact exists
- **THEN** the report marks the conversion unavailable and does not substitute one or a later-dated rate

#### Scenario: Explicit correction retains the prior basis
- **WHEN** the person explicitly replaces the active manual rate for the same directional pair and date
- **THEN** the prior immutable fact remains in retained history, one reviewed replacement becomes active for new reads and accepted ledger event bases stay unchanged

#### Scenario: Original identity replay and changed payload
- **WHEN** an accepted manual observation is replayed using the same identity, replacement identity and payload
- **THEN** storage returns the retained fact without a second fact or revision; the same identity with a changed pair, date, rate or replacement identity conflicts

#### Scenario: Failure and stale concurrent revision
- **WHEN** saving fails, is cancelled before durable acceptance, or the reviewed preference revision is stale
- **THEN** the prior accepted reporting currency and active facts remain intact and editable inputs remain available for a deliberate retry

#### Scenario: Same-day correction must name the active fact
- **WHEN** a new manual fact has the same directional pair and date as an active fact but supplies no matching replacement identity
- **THEN** acceptance conflicts rather than silently replacing it or feeding conflicting same-day rates into calculation

### Requirement: Opt-in central-bank rate feed

Settings SHALL offer one central-bank rate feed that is off by default. The feed
SHALL start only after the person accepts a disclosure that names the bank host
and what the bank sees. A manual rate of the same currencies and day SHALL win
over a feed rate.

#### Scenario: The feed turns on only after its disclosure
- **WHEN** the person chooses a bank in Settings > Currency and rates > Rate feed
- **THEN** a confirmation names the bank host and states that no accounts, records or amounts are sent, and the feed starts only after Turn on

#### Scenario: Feed rates are exact, dated and retained for 400 days
- **WHEN** the feed reads its bank once a day at launch or on Update now
- **THEN** each row becomes an exact rate of one unit against the bank currency for its date, and rates older than 400 days are dropped

#### Scenario: Manual wins and Off drops the feed rates
- **WHEN** a manual rate exists for the same currencies and day as a feed rate, or the person turns the feed off or chooses another bank
- **THEN** reports use the manual rate, and Off or another bank removes the stored rates of the earlier feed
