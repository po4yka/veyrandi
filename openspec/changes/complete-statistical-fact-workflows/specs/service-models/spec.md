## ADDED Requirements
### Requirement: Reviewable statistical profiles
The HTML mockup SHALL retain reviewed local components and original/adjusted values with measure, geography, unit, period, tax basis, cohort, ownership and coverage. Missing components SHALL remain missing. Ledger-derived input SHALL require review and SHALL change no financial record. Household allocation SHALL require the selected source rule and explicit counts.

#### Scenario: Explicit negative wealth
- **WHEN** owned assets are 240000 and liabilities are 260000 with compatible dates and complete coverage
- **THEN** the comparison input is -20000
- **AND** missing liabilities cannot become zero

### Requirement: Inspectable bounded public retrieval
The mockup SHALL expose metric approval, rights, provenance, cadence and retention before retrieval. Public query metadata SHALL exclude private profile and ledger values. Only a complete bounded validated release SHALL publish atomically. Failure, cancellation and bounded retry SHALL preserve an allowed last-good snapshot and correct success time.

#### Scenario: Incomplete revision
- **WHEN** a valid release is active and a refresh is partial or incompatible
- **THEN** the active revision and success time remain unchanged
- **AND** the incomplete revision cannot supply a current fact

### Requirement: Conservative comparison and reach routes
The mockup SHALL match the canonical contract fields or retain an approved transformation. It SHALL show source-supported strict-below/tie/above results or threshold bands without extrapolation. Population and cohorts SHALL match the distribution contract and preserve uncertainty and outward rounding. Unavailable results SHALL name the failing basis.

#### Scenario: Matching adults and band
- **WHEN** a compatible profile has a 60–70% strict-below interval among 10000 adults
- **THEN** the exact reach is 6000–7000 adults
- **AND** a display quantum of 400 gives approximately 6000–7200, never an all-age world count

### Requirement: Published cost context routes
CPI, PPP and aggregate context SHALL expose exact input, source/basket/purpose, population, periods, factors and formula. Context SHALL preserve the original ledger value and SHALL NOT invent item-price changes or personal wages. Unsupported factors or contracts SHALL block the affected result.

#### Scenario: Basket alignment
- **WHEN** a selected compatible amount is 80 and approved basket indexes are 100 and 110
- **THEN** its later basket equivalent is 88
- **AND** the original amount remains 80

### Requirement: Retained statistical fact control
Current facts SHALL reflect current compatible inputs. Saved facts SHALL preserve immutable input/result/source snapshots, expose staleness and support inspection, favorites, hide/revisit, recalculation and local Trash. Topics/reminders and reviewed sharing SHALL be explicit. Hidden/locked or revoked-book data and restricted source rights SHALL prevent disclosure.

#### Scenario: Source revision and retained evidence
- **WHEN** a saved CPI fact used index 110 and a valid later revision uses 121
- **THEN** the saved result stays 88 with its original evidence and a stale notice
- **AND** recalculation produces a separate 96.80 result without rewriting an exported copy
