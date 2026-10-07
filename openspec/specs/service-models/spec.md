# service-models Specification

## Purpose
Model service requests, permissions and outcomes while preserving local and backend-free operating boundaries.

## Requirements

### Requirement: Complete service record families
The domain SHALL model local identity, membership, invitations and grants; device authorization, key epochs, wrapped grants, encrypted envelopes and recovery descriptors; providers, opaque credential handles, source capabilities, bindings and checkpoints; external action intent/results; AI profiles, scoped consent, conversations/runs, manifests, proposals and usage; statistics, automation, settings, entitlements, reminders, exports and restore review.

#### Scenario: Opaque protection records
- **WHEN** a caller constructs a key grant or source profile
- **THEN** it holds wrapped/public descriptor values or an opaque credential handle, never a credential or plaintext key field

### Requirement: Service lifecycle and scope checks
Pure validation SHALL reject wrong-space references, expired grants, inconsistent key epochs, empty protected payloads, premature final cursors, unauthorized consent scope and impossible usage. Payer, recipient and authority SHALL remain independent. Model validation MUST NOT imply cryptographic verification, enforced remote roles or executed provider actions.

#### Scenario: Incomplete feed and consent
- **WHEN** an incomplete multi-page source batch tries to publish a final cursor, or an AI run exceeds selected consent
- **THEN** model validation rejects it
- **AND** no financial or remote operation occurs

### Requirement: Statistical compatibility
Core SHALL require matched metric, population, geography, vintage, gross/net, unit, period, coverage and declared price/normalization basis or an explicitly permitted transformation. Source activation and retrieval remain separate. Missing contract inputs MUST NOT be inferred from user language or country.

#### Scenario: Incompatible metric
- **WHEN** household gross income is compared with an individual net-income distribution without an approved transform
- **THEN** the comparison is unavailable with a reason.

### Requirement: Conservative distribution position
Core SHALL calculate empirical weighted strict-below/equal/above shares and approved threshold bands without invented interpolation or tail extrapolation. Weights are nonnegative with positive total. Population reach requires a matched population and preserves rank uncertainty with outward display bounds.

#### Scenario: Ties and grouped quantiles
- **WHEN** empirical values are 10,20,20,30 with equal weights and selected value 20
- **THEN** strictly below is 0.25, equal is 0.50 and above is 0.25; grouped 25%-50% thresholds remain a band.

### Requirement: Local evidence matching suggestions
Core SHALL group scoped stable external identities and preserve explicit match, different and correction decisions. Amount/date/merchant fingerprints produce review candidates only. Pending evidence MUST NOT become an accepted actual or overwrite a user correction.

#### Scenario: Fingerprint candidate
- **WHEN** two observations share amount/date but have different stable external identities
- **THEN** the result is a candidate rather than automatic deduplication or a posted movement.

### Requirement: Complete current archive record families
The current archive manifest SHALL classify every implemented domain record family, including accepted calculation links and forecast assumptions, and SHALL name a non-restorable set. The non-restorable set holds device authorizations, replica checkpoints, sync conflicts, key grants, encrypted envelopes, feed checkpoints, provider profiles and statistical observations; a device, a credential or a publisher supplies them again, and restore review SHALL reject them even when their family is in the manifest. Restore review SHALL accept correctly declared implemented records and reject a record declared in the wrong family.

#### Scenario: New planning and life record inventory
- **WHEN** an archive includes card reserve bindings and links, subscription actual links, forecast assumptions, component fulfilment, plan deposit settlements and bill settlements with correct families
- **THEN** restore coverage validates each implemented record without an unknown-family error.

#### Scenario: Device-local record
- **WHEN** a restore selection names a device authorization and the manifest includes the access family
- **THEN** archive validation fails with a scope mismatch error

### Requirement: Evidence pair review and candidate eligibility
Evidence matching SHALL suppress a fingerprint candidate only for the pair of observations that a recorded decision names together, and only for the stable identity of each observation. A decision on one pair MUST NOT silence another candidate that involves one of its members. A later observation with the same stable external identity as a decided observation SHALL inherit the decision. Evidence that carries a correction link, or shares a stable identity with such evidence, SHALL form no candidate. Observations with the removed or reversed status and observations in the trash SHALL form no candidate, and SHALL stay in their identity group. A candidate SHALL need equal amount and financial date. Equal non-empty normalized merchant labels on both sides SHALL give the amount, date and merchant basis; a missing or different label SHALL give the amount and date basis and MUST NOT remove the candidate. Active evidence without a non-zero amount or a financial date SHALL be listed as not fingerprintable and MUST NOT be skipped silently. The work SHALL grow with the evidence count plus the candidate count, not with the square of the evidence count.

#### Scenario: Decision on one pair
- **WHEN** evidence A and B have a separate decision and a third evidence C has the same amount and date as B
- **THEN** the pair A and B is not a candidate
- **AND** the pair B and C and the pair A and C are candidates

#### Scenario: Provider refresh of a decided pair
- **WHEN** a new observation with the same stable external identity as A arrives after the decision on A and B
- **THEN** the new observation and B are not a candidate

#### Scenario: Mixed merchant labels
- **WHEN** two observations share amount and date and only one has a merchant label, or the labels differ
- **THEN** the pair is a candidate with the amount and date basis
- **AND** equal labels give the amount, date and merchant basis

#### Scenario: Removed and reversed observations
- **WHEN** an observation has the removed or reversed status
- **THEN** it forms no candidate
- **AND** it remains in its identity group

#### Scenario: Evidence that cannot be fingerprinted
- **WHEN** active evidence has no financial date or has a zero or missing amount
- **THEN** the result lists it as not fingerprintable

### Requirement: Identity group order and conflict flag
Each identity group SHALL order its observations by observation instant, then external revision, then identifier, so the latest observation is the last one. A group SHALL require review when its observations carry more than one distinct non-empty amount or more than one distinct financial date. The flag SHALL describe the observation data only; recorded decisions MUST NOT clear it.

#### Scenario: Changed date
- **WHEN** two observations with one stable identity have the same amount and different financial dates
- **THEN** the group requires review

#### Scenario: Observation order
- **WHEN** a group holds three observations whose identifiers sort in a different order than their observation instants
- **THEN** the observations are listed by instant, then external revision, then identifier

### Requirement: Evidence decision consistency
Evidence matching SHALL reject a decision set that contradicts itself. A separate decision SHALL name at least two evidence items. One evidence item MUST NOT be matched to two different ledger events. One pair of evidence items MUST NOT be both separated and matched. A rejected set SHALL produce no candidate.

#### Scenario: Single-item separate decision
- **WHEN** a separate decision names one evidence item
- **THEN** matching fails with an invalid value error

#### Scenario: Contradicting outcomes
- **WHEN** one evidence item is matched to event X by one decision and to event Y by another
- **THEN** matching fails with a conflict error

### Requirement: Calendar and settings records
The week start SHALL use ISO weekday numbers, Monday 1 through Sunday 7, with Monday as the default; a single conversion SHALL give the Foundation number. A calendar time zone SHALL be a member of the known time zone identifier list; legacy abbreviations such as EST SHALL be rejected. The domain MUST NOT keep a target market type that no calculation reads. App settings, person settings and entitlement evidence SHALL be local, non-versioned records without sync metadata.

#### Scenario: Week start numbering
- **WHEN** calendar preferences are built with week start 7
- **THEN** the week starts on Sunday and the Foundation number is 1
- **AND** week start 0 or 8 is rejected

#### Scenario: Legacy time zone abbreviation
- **WHEN** calendar preferences or a reminder schedule use the identifier EST
- **THEN** construction fails with an invalid value error
- **AND** the identifier America/New_York is accepted

### Requirement: Dashboard block identity
A dashboard block kind SHALL be one of cash flow, accounts, upcoming payments, categories, context, insights, capital, plans, budget, subscriptions, goals or debt. A dashboard layout SHALL hold at most one block per kind and SHALL identify a block by its kind. An empty layout and a layout with every block hidden SHALL be valid, because the design shows a dedicated state for them.

#### Scenario: Duplicate kind
- **WHEN** a layout holds two blocks of the kind accounts
- **THEN** construction fails with a duplicate identity error

#### Scenario: Default arrangement
- **WHEN** a layout lists cash flow, accounts, upcoming payments, categories, context and insights in that order
- **THEN** the layout is valid and keeps the order

### Requirement: Archive coverage of every record type
Every domain entity type SHALL belong to exactly one archive record family or to the non-restorable set. A test SHALL fail when a new entity type has no classification.

#### Scenario: New entity type without coverage
- **WHEN** a type conforms to the domain entity protocol and appears in no family and not in the non-restorable set
- **THEN** the coverage guard test fails and names the type

### Requirement: Reminder topic and target pairing
A reminder definition SHALL carry a topic from a closed set: obligation, subscription, plan or warranty. The target of a definition SHALL be a record type that the topic allows, in the same space as the definition. Security, reminder and other non-schedulable records MUST NOT be reminder targets. The schedule time zone SHALL be a known identifier, and a day schedule SHALL carry a local time of day.

#### Scenario: Wrong target type
- **WHEN** a reminder with the obligation topic targets a key grant or another reminder
- **THEN** construction fails with an invalid value error

#### Scenario: Day schedule time
- **WHEN** a day schedule has a time of day of 25:00
- **THEN** construction fails with an invalid value error

### Requirement: Reminder delivery integrity
A reminder delivery SHALL carry the occurrence it answers, as a local date and time, and SHALL be checked against its reminder definition: same definition and space, and for a day schedule the scheduled day and time. A delivery for a disabled definition SHALL be allowed only in the blocked state. A delivery state SHALL change only along the allowed transitions: scheduled to generated, notified, missed or blocked; generated to notified, missed or blocked; blocked to scheduled; and unknown to any state. A notified delivery SHALL carry its delivery instant and no other delivery SHALL.

#### Scenario: Disabled definition
- **WHEN** a notified delivery is checked against a disabled definition
- **THEN** the check fails with an invalid state error

#### Scenario: Backward transition
- **WHEN** a notified delivery is moved back to scheduled
- **THEN** the transition is rejected with an invalid state error

#### Scenario: One occurrence twice
- **WHEN** two deliveries of one definition name the same occurrence
- **THEN** both deliveries give the same occurrence key, so a caller can detect the duplicate

### Requirement: Resolved context period and space
A resolved context input SHALL accept only references that lie in the space of its snapshot. When the disclosure names a period, the query period and the date of every retained input that has dates SHALL lie inside it. A snapshot with retained inputs outside the disclosed period MUST be rejected, because their values would leave the consented period.

#### Scenario: Retained input outside the period
- **WHEN** the disclosure covers October and a retained input is dated in September
- **THEN** construction fails with a scope mismatch error

#### Scenario: Foreign space reference
- **WHEN** a snapshot refers to a record in another space that the disclosure lists
- **THEN** construction fails with a scope mismatch error

### Requirement: Protected payload privacy
A protected payload SHALL print only its format identifier and byte count in every textual description, debug description and reflection, so records that hold wrapped key or recovery bytes cannot reveal them in logs or test output.

#### Scenario: Reflection of a key grant
- **WHEN** a key grant with the bytes 1, 2, 3 is dumped or described
- **THEN** the output holds the format identifier and the count 3
- **AND** it holds no byte values

### Requirement: Key epoch lifecycle
A key epoch SHALL be current, pending or retired. A set of epochs for one space SHALL have unique identifiers and unique generations, at most one current epoch and at most one pending epoch, retired generations below the current generation, and a pending generation above it. A pending epoch SHALL stand for an interrupted rotation and MUST NOT accept a key grant.

#### Scenario: Two current epochs
- **WHEN** a set holds two current epochs for one space
- **THEN** validation fails with a conflict error

### Requirement: Distinct key grant failures
A key grant check SHALL report each failure cause as its own error: recipient revoked, recipient suspended, recipient inactive, stale access revision, epoch retired, epoch pending, epoch inactive, grant inactive, and grant issued before its epoch. A member recipient SHALL be bound to the role grant that holds its access revision, with the same space and member. A grant issue time earlier than the epoch creation time by more than 300 seconds SHALL be rejected; the tolerance covers clock skew between devices.

#### Scenario: Revoked device
- **WHEN** a key grant is checked against a revoked device
- **THEN** the error says the recipient is revoked
- **AND** a suspended device gives a different error

#### Scenario: Member with another access generation
- **WHEN** a member grant is checked with an access revision that differs from the role grant revision
- **THEN** the error says the access revision is stale

### Requirement: Envelope epoch purpose
An encrypted envelope SHALL check its epoch for a stated purpose. A write SHALL need a current epoch with an active record. A historical read SHALL need an active epoch record in the right space and MAY use a retired epoch, because older data stays readable. A retired epoch for a key grant SHALL be rejected, because a grant gives new access.

#### Scenario: Write with a retired epoch
- **WHEN** an envelope is checked for a write against a retired epoch
- **THEN** the check fails with an epoch retired error
- **AND** the same epoch passes a historical read

### Requirement: Statistical dataset records
A statistical observation SHALL be a global published dataset record without a space. It SHALL be built only when its value agrees with its definition: a money value in the reporting currency for income, consumption and net wealth, and a duration value for work time and saving time; an unknown value and a date value SHALL be rejected. A statistical observation MUST NOT be restorable from an archive, because its publisher can supply it again. A saved fact SHALL pin the revision of its calculation snapshot, SHALL be checked against its profile and snapshot, and SHALL reject a result whose currency or kind disagrees with the profile definition.

#### Scenario: Currency mismatch
- **WHEN** an observation for an EUR income definition carries a USD value
- **THEN** construction fails with a currency mismatch error

#### Scenario: Stale snapshot
- **WHEN** a saved fact pins snapshot revision 1 and the checked snapshot has revision 2
- **THEN** the check fails with a conflict error

### Requirement: Export coverage and state
A coverage manifest SHALL derive its attachment flag from its family set and SHALL allow the drafts flag only with the source evidence family. A full backup SHALL cover every record family. An export request SHALL carry an explicit request identifier. A new export job SHALL start in the preparing state and SHALL change state only along the allowed transitions: preparing to ready, failed or cancelled; ready to delivering, failed or cancelled; delivering to complete, partial, failed, cancelled or unknown; unknown to complete, partial or failed. An encrypted archive SHALL take its format from its payload.

#### Scenario: Partial full backup
- **WHEN** a full backup is built over one family
- **THEN** construction fails with an invalid value error

#### Scenario: Skipped state
- **WHEN** a preparing export job is moved to complete
- **THEN** the transition fails with an invalid state error

### Requirement: Restore selection integrity
A restore selection SHALL name at least one record. A replace restore SHALL have exactly one source space. A new-space restore SHALL fail archive validation when its destination space is any space in the archive manifest. Restoring a revoked consent or an entitlement is not defined until the restore executor exists, and this change MUST NOT widen it.

#### Scenario: Destination inside the archive
- **WHEN** a new-space restore targets a space that the manifest lists as another source space
- **THEN** archive validation fails with an invalid state error

#### Scenario: Empty or merged replace
- **WHEN** a selection has no record, or a replace restore maps two source spaces
- **THEN** construction fails with an invalid value or invalid state error
