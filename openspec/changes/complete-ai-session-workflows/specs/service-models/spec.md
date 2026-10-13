## ADDED Requirements
### Requirement: Reviewable retained AI sessions
The HTML mockup SHALL retain current-book attempt metadata and immutable completed result snapshots. It SHALL provide inspection, explicit save/dismiss, reviewed export and local trash with a 30-day policy. Revoked access SHALL block disclosure. Follow-ups SHALL keep one thread only while scope, source snapshot, route, model and profile remain authorized.

#### Scenario: Completed request and follow-up
- **WHEN** a validated request completes and the user opens Analysis runs
- **THEN** its scope, cutoff, profile/model, result and usage are inspectable
- **AND** a same-scope follow-up joins its thread without changing any ledger record

#### Scenario: Source or access changes
- **WHEN** records change or selected-book access is removed
- **THEN** the stored result remains immutable and is respectively stale or unavailable
- **AND** a fresh run needs current authorization

### Requirement: Explicit model capability and profile review
The mockup SHALL expose payer, account/workspace, recipient policy, catalog retrieval time and task capabilities separately from secrets. Missing permission, stale/retired/changed alias and unknown required capability SHALL stop generation. Route changes SHALL require new disclosure review and never silently select a paid fallback.

#### Scenario: Catalog is not permission
- **WHEN** a listed model has no account permission or required structured/tool capability
- **THEN** selection cannot authorize a financial request

### Requirement: Usage and uncertain charges
The mockup SHALL distinguish estimates, reported token use, calculated cost, reported provider charge and unknown settlement. A timeout or stopped external run SHALL retain the original identity and unknown charge until evidence resolves it. Retries SHALL be distinct visible attempts with possible additional cost.

#### Scenario: Timeout recovery
- **WHEN** an external request times out and its original receipt is unknown
- **THEN** charge status remains unknown without financial writes or automatic retries
- **AND** later receipt evidence can resolve that attempt without changing other attempts

### Requirement: Bounded periodic review policy
The mockup SHALL review cadence, fixed scope, route/recipients, cost allowance, consent expiry and notification privacy before enabling a periodic policy. Pause/revoke, missing credentials/access/readiness and exhausted allowance SHALL block generation. Stable policy/period identity SHALL coalesce missed work and prevent duplicate reviews.

#### Scenario: Denied notification and repeated delivery
- **WHEN** an authorized manual or simulated due review completes with notifications denied
- **THEN** the result remains in Analysis runs
- **AND** repeated delivery for that policy period produces no duplicate run
