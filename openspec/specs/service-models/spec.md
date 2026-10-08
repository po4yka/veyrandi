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

### Requirement: AI run lifecycle and authority
Authorizing an AI run SHALL require an active run, an active conversation and an open run state (preparing, authorized, generating or provisional). The caller SHALL supply the acting principal, and the consent owner MUST equal that principal. Payer and authority stay independent: a user-account payer need not be the consent owner.

#### Scenario: Cancelled or inactive run
- **WHEN** a run is cancelled, failed, refused, validated, unknown, archived or trashed, or its conversation is not active
- **THEN** authorization is rejected as an invalid state
- **AND** a preparing run with an active conversation is authorized

#### Scenario: Consent from another identity
- **WHEN** the consent owner differs from the run's acting principal
- **THEN** authorization is rejected
- **AND** it is accepted when the owner equals the principal

### Requirement: AI profile and provider binding
Authorizing an AI run SHALL check the conversation's AI profile and its provider profile. The profile identity MUST equal the conversation profile, the profile funding MUST equal the request funding, and the provider MUST equal the profile provider. A non-local provider SHALL appear by its service identifier in the request recipients. A credential on the provider MUST belong to the acting principal.

#### Scenario: Funding differs from the profile
- **WHEN** the request is funded by the application and the AI profile is funded by a user account
- **THEN** authorization is rejected

#### Scenario: Remote provider missing from recipients
- **WHEN** a provider-hosted route has an empty request recipient set
- **THEN** authorization is rejected
- **AND** a local route with an empty recipient set is authorized

### Requirement: Distinct consent failures
Checking consent against a request SHALL report the failing axis. A request scope outside the consent scope, a recipient outside the consent recipients and a funding payer that differs from the consent funding SHALL each fail with a different error. A revoked or expired consent fails before these checks.

#### Scenario: Recipient outside consent
- **WHEN** the request names a recipient that the consent does not list and the scope fits
- **THEN** the error names an unconsented recipient, not a scope mismatch

#### Scenario: Funding differs from consent
- **WHEN** the request funding differs from the consent funding and the scope and recipients fit
- **THEN** the error names unconsented funding, not a scope mismatch

### Requirement: Consent scope and identifier consistency
An analysis scope that includes private documents SHALL also include the attachments domain. Recipient identifiers, model identifiers and language codes SHALL be trimmed, and a blank value or a value with a control or format character SHALL be rejected. Recipient identifiers stay case-sensitive.

#### Scenario: Private documents without attachments
- **WHEN** a scope sets private documents and lists only the activity domain
- **THEN** construction fails as an invalid value

#### Scenario: Blank or padded recipient
- **WHEN** a consent lists the recipient "  " or " provider "
- **THEN** the blank value is rejected
- **AND** the padded value is stored as "provider"

### Requirement: Context manifest coverage and disclosure
A context manifest SHALL cover every domain of the run request scope: the union of its input domains and its omitted domains MUST equal the request scope domains. Each input SHALL list the full set of domains that its resolved snapshot discloses, and that set MUST equal the resolved disclosure domains. An input domain MUST NOT also be an omitted domain, and construction SHALL reject that overlap. A manifest with no inputs is valid only when every domain is omitted.

#### Scenario: Silently missing domain
- **WHEN** the request scope names activity and budgets, and the manifest covers only activity
- **THEN** validation fails with a missing reference for the budgets domain
- **AND** declaring budgets as omitted makes the manifest valid

#### Scenario: Under-reported disclosure
- **WHEN** a snapshot discloses activity and attachments and its input lists only activity
- **THEN** validation fails with a scope mismatch

#### Scenario: Input domain also omitted
- **WHEN** a manifest lists an input for activity and also omits activity
- **THEN** construction fails with a scope mismatch

### Requirement: Context cutoff covers its snapshots
A context manifest cutoff SHALL NOT precede the calculation instant of any resolved snapshot. The financial-date cutoff of a snapshot SHALL NOT be later than the UTC calendar day of the manifest cutoff plus one day, because the run carries no time zone and one day covers every UTC offset.

#### Scenario: Cutoff before calculation
- **WHEN** the manifest cutoff is earlier than a snapshot's calculation instant
- **THEN** validation fails as an invalid state
- **AND** a cutoff equal to that instant is valid

#### Scenario: Financial cutoff after the manifest cutoff
- **WHEN** a snapshot was calculated before the manifest cutoff but its financial cutoff is more than one day after the UTC day of the manifest cutoff
- **THEN** validation fails with `invalidState`

### Requirement: Proposal consistency and run link
An analysis proposal SHALL carry at least one distinct evidence reference. Its proposed change MUST fit its target: a classification applies only to an event, a funding amount only to a funding target, a date to an event, plan or recurrence, an amount to an event, budget, plan or recurrence, and a note to any target. A proposal SHALL validate only against a validated, active run of the same ID whose request scope domains include a domain of the target.

#### Scenario: Incompatible change
- **WHEN** a classification change targets a category
- **THEN** construction fails as an invalid value

#### Scenario: Missing or repeated evidence
- **WHEN** a proposal has no evidence, or lists one evidence reference twice
- **THEN** construction fails

#### Scenario: Run not validated
- **WHEN** a proposal is validated against a run whose state is generating
- **THEN** validation fails as an invalid state
- **AND** it passes for a validated run whose scope includes the target domain

### Requirement: Usage record funding
A usage record SHALL validate against its run: the run identity and space MUST match, and the record funding MUST equal the run request funding. Estimated, reported and settled costs may use different currencies, because an estimate and a settlement can differ legitimately.

#### Scenario: Funding differs from the run
- **WHEN** a usage record is funded by a user account and its run is funded by the application
- **THEN** validation fails with a funding mismatch
- **AND** a record with the same funding passes

### Requirement: Automation profile authority
An automation profile SHALL authorize an action only while its lifecycle state is active, for every posting policy. Under unattended posting it SHALL authorize only a deterministic write. A non-write action and a reviewed write SHALL fail with different messages.

#### Scenario: Inactive profile
- **WHEN** an archived or trashed profile with unattended posting validates a deterministic write
- **THEN** validation fails as an invalid state
- **AND** an active profile accepts it

#### Scenario: Wrong action kind under unattended posting
- **WHEN** an unattended profile validates a query action and then a reviewed write
- **THEN** both fail as an invalid state, with different messages

### Requirement: Invocation access currency
An action invocation SHALL reject a current access revision that differs from its expected access revision, in space or generation, as a conflict.

#### Scenario: Stale access
- **WHEN** the access generation has advanced since the invocation was recorded
- **THEN** the currency check fails as a conflict
- **AND** it passes for an equal revision

### Requirement: Review checkpoint approval
A review checkpoint SHALL NOT be approved with an empty expected-version map. A currency check SHALL require an approved, active checkpoint and a current revision equal to the expected revision for every expected record; a missing or changed revision fails as a conflict.

#### Scenario: Vacuous approval
- **WHEN** a checkpoint is built as approved with no expected versions
- **THEN** construction fails as an invalid state

#### Scenario: Record changed after review
- **WHEN** one expected record has a newer revision at check time, or is missing
- **THEN** the currency check fails as a conflict
- **AND** it passes when all revisions match

### Requirement: Automation outcome consistency
An automation outcome SHALL validate against its invocation and command result. The command operation identifier MUST equal the invocation operation identifier. A saved outcome requires a committed command result. A draft-created, empty, blocked, cancelled or deferred outcome MUST NOT link a committed command result. Partial, failed and unknown outcomes may link any command result.

#### Scenario: Saved outcome with a rejected command
- **WHEN** a saved outcome links a rejected or unresolved command result
- **THEN** validation fails as an invalid state

#### Scenario: Different operation
- **WHEN** the command result has another operation identifier
- **THEN** validation fails with a conflict

#### Scenario: Blocked outcome with a committed command
- **WHEN** a blocked outcome links a committed command result
- **THEN** validation fails as an invalid state

### Requirement: Provider authentication and route
A provider profile SHALL reject a credential reference whose authentication is local-only. The local route already holds no credential, so a local-only credential is never valid. A remote route does not require a credential.

#### Scenario: Local-only credential
- **WHEN** a direct route holds a credential with local-only authentication
- **THEN** construction fails as an invalid value
- **AND** a direct route with a native OAuth credential, or with no credential, is accepted

### Requirement: Normalized identifier text
Identifiers, labels, connector and contract names, account identifiers, cursors and provider references in the owned integration records SHALL be trimmed and MUST NOT be blank, contain a control or format character, or exceed their length bound. Equal text after trimming SHALL compare equal.

#### Scenario: Blank identifiers
- **WHEN** a service identifier, label, connector identifier, account identifier, action identifier or cursor is whitespace-only
- **THEN** construction fails as an invalid value

#### Scenario: Padded identifier
- **WHEN** a service identifier is " service "
- **THEN** the stored value equals "service"

### Requirement: Source region eligibility
Source eligibility region codes SHALL be two ASCII letters, trimmed and upper-cased. Capability support SHALL normalize the caller's region code the same way and match it exactly. A region code does not expand to other codes.

#### Scenario: Case and padding
- **WHEN** a capability lists "US" and a caller asks for " us "
- **THEN** the capability supports the dataset in that region

#### Scenario: Invalid region code
- **WHEN** eligibility lists " " or "USA"
- **THEN** construction fails as an invalid value
- **AND** a capability for "EU" does not support region "DE"

### Requirement: Feed scope and capability consistency
A feed scope SHALL validate against a source capability and a provider profile for a region. The connector identifier MUST equal the capability connector identifier, the connection MUST be the profile identifier, the profile service identifier MUST equal the connector identifier, and the capability MUST support the dataset in the region. One connection generation covers scope changes; a scope change bumps that generation.

#### Scenario: Mismatched connector
- **WHEN** a scope names another connector than the capability
- **THEN** validation fails with a scope mismatch

#### Scenario: Unsupported dataset or region
- **WHEN** the capability does not list the dataset, or is unavailable in the region
- **THEN** validation fails with a scope mismatch
- **AND** a supported dataset in a supported region passes

### Requirement: Feed progress and checkpoint currency
A staged feed progress SHALL carry a batch-start or staged-page cursor. A complete feed progress MUST NOT carry a staged-page cursor, and it may carry no final cursor for a cursorless snapshot source. A feed checkpoint is current only while it is active and its connection generation equals the supplied generation.

#### Scenario: Contradictory cursors
- **WHEN** a complete progress carries a staged-page cursor, or a staged progress carries no cursor
- **THEN** construction fails as an invalid state

#### Scenario: Inactive or stale checkpoint
- **WHEN** a trashed checkpoint, or a checkpoint of an older generation, is checked
- **THEN** the check fails
- **AND** an active checkpoint of the same generation passes

### Requirement: Unique external account binding
At most one active binding SHALL exist for an external account identity. Checking a set of bindings SHALL reject two active bindings with the same identity as a duplicate. Trashed and archived bindings are ignored.

#### Scenario: Duplicate binding
- **WHEN** two active bindings map the same external account to different accounts
- **THEN** the set check fails with a duplicate identity
- **AND** the set passes when one binding is trashed

### Requirement: Invitation expiry and authority
An invitation SHALL have an expiry instant. Accepting it SHALL require an active inviter with the invite permission and a current access revision, requested permissions that are a subset of the inviter's grant, and an accepting identity equal to the recipient identity when one is set.

#### Scenario: Open-ended invitation
- **WHEN** invitation terms have no expiry
- **THEN** construction fails as an invalid value

#### Scenario: Over-granting inviter
- **WHEN** an invitation asks for a permission that the inviter's grant lacks, or the inviter lacks the invite permission
- **THEN** acceptance fails
- **AND** a pending invitation within the inviter's grant, accepted by its recipient before expiry, passes

#### Scenario: Wrong recipient
- **WHEN** a different identity accepts an invitation that names a recipient
- **THEN** acceptance fails with a scope mismatch

### Requirement: Provider action terms
Provider action terms SHALL use an amount that is exact at the currency's minor units. A payment, transfer or exchange SHALL carry an amount and a source account. A quote expiry SHALL be allowed only for an exchange. A card control or a cancellation MUST NOT carry an amount. An action intent SHALL reject a quote expiry that is not later than its creation instant, and a quote check at or after the expiry SHALL fail as expired.

#### Scenario: Excess precision and missing fields
- **WHEN** a payment has amount 10.005 USD, or a transfer has no source account
- **THEN** construction fails

#### Scenario: Quote on a payment
- **WHEN** a payment carries a quote expiry, or a card control carries an amount
- **THEN** construction fails as an invalid value

#### Scenario: Expired quote
- **WHEN** an exchange quote is checked at its expiry instant
- **THEN** the check fails as expired
- **AND** one second earlier it passes

### Requirement: Provider result references
A confirmed or pending authorization result SHALL carry a trimmed non-empty provider reference. A draft SHALL NOT be a result state. Other states may omit the reference, but a present reference MUST NOT be blank.

#### Scenario: Confirmed without reference
- **WHEN** a confirmed or pending result has no provider reference
- **THEN** construction fails as an invalid value
- **AND** a failed result without a reference is accepted

### Requirement: Provider outcome evidence
Linking an accepted ledger event to a provider outcome SHALL require source evidence. Validation SHALL require a confirmed authorization result that has a financial effect, so a trashed result does not validate.

#### Scenario: Event without evidence
- **WHEN** an outcome links an accepted event and no source evidence
- **THEN** construction fails with a missing reference

#### Scenario: Trashed result
- **WHEN** the confirmed authorization result is trashed
- **THEN** validation fails as an invalid state
- **AND** an active confirmed result with evidence passes

### Requirement: Specific statistical incompatibility reason
A statistical comparison that is unavailable because the selected contract differs from the reference contract SHALL name the first differing contract field in its gap. The fields SHALL be checked in this order: metric, geography, population, reference year, currency, period, vintage, income basis, cohort, components, price basis, normalization, unit. The gap text MUST be "incompatible metric contract: " followed by the field name.

#### Scenario: Different geography
- **WHEN** a selected contract and a reference contract differ only in geography and no transform is given
- **THEN** the comparison is unavailable with the gap "incompatible metric contract: geography"

#### Scenario: Several differences
- **WHEN** the contracts differ in vintage and in price basis
- **THEN** the gap names vintage

### Requirement: Statistical contract identity
A statistical contract SHALL contain visible, trimmed text for its vintage, cohort, components, price basis and normalization, and MUST reject text that is empty after trimming whitespace or that contains control or invisible format characters. An income contract SHALL have a gross or net income basis. A contract for any other metric SHALL have the basis not applicable. Missing contract inputs MUST NOT be inferred.

#### Scenario: Whitespace-only text
- **WHEN** a contract is built with a vintage of three spaces
- **THEN** it fails as an invalid value

#### Scenario: Income without basis
- **WHEN** an income contract is built with the basis not applicable
- **THEN** it fails as an invalid value
- **AND** a net wealth contract with the basis net fails the same way

#### Scenario: Trimmed identity
- **WHEN** two contracts differ only by surrounding whitespace in the cohort
- **THEN** their cohorts and the contracts are equal

### Requirement: Statistical transform scope
An approved statistical transform SHALL connect two contracts of the same metric and the same unit kind. A transform between different metrics, or between a money unit and a duration unit, MUST fail as an invalid value, and no transform SHALL convert one metric into another.

#### Scenario: Cross-metric transform
- **WHEN** a transform from an income contract to a net wealth contract is built with factor 1
- **THEN** construction fails as an invalid value

#### Scenario: Same-metric transform
- **WHEN** a transform from gross income to net income has factor 0.8
- **THEN** it is accepted and the comparison scales the selected value by 0.8

### Requirement: Population reach unavailability reason
Population reach SHALL return an unavailable result with the reason of the failing step. If the statistical comparison is unavailable, the result MUST carry the comparison gaps, or "unavailable statistical comparison" when it has none. If the comparison belongs to a different calculation context, the gap MUST be "unmatched calculation context". If the population contract differs from the compared reference contract, the gap MUST be "unmatched population". The result MUST NOT carry a count in any unavailable case.

#### Scenario: Upstream gap kept
- **WHEN** the comparison is unavailable with the gap "unsupported distribution tail"
- **THEN** population reach is unavailable with the gap "unsupported distribution tail"

#### Scenario: Different population
- **WHEN** the population contract differs from the reference contract
- **THEN** population reach is unavailable with the gap "unmatched population"

#### Scenario: Display quantum
- **WHEN** rank bounds are 0.60 to 0.70, the population is 10000 and the display quantum is 400
- **THEN** the exact bounds are 6000 to 7000
- **AND** the display bounds are 6000 to 7200, rounded outward to multiples of 400

### Requirement: Evidence matching validates account bindings
The evidence matching records SHALL accept external account bindings. Evidence matching MUST fail with a duplicate identity when two active bindings claim the same external account identity, when two bindings share a record ID, or when a binding belongs to another space. Trashed and archived bindings MUST NOT count for uniqueness. Evidence matching SHALL capture each supplied binding as a calculation input.

#### Scenario: Duplicate active binding
- **WHEN** evidence matching receives two active bindings for one external account identity
- **THEN** the call fails with a duplicate identity

#### Scenario: Inactive duplicate
- **WHEN** one of the two bindings is archived
- **THEN** the call succeeds and the result lists both bindings as captured inputs

#### Scenario: Foreign binding
- **WHEN** a binding belongs to another space
- **THEN** the call fails with a scope mismatch
