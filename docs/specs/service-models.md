---
paths:
  - Sources/VeyrandiCore/Domain/Integration
  - Sources/VeyrandiCore/Domain/Analytics/DistributionModels.swift
  - Sources/VeyrandiCore/Domain/Analytics/DistributionThresholds.swift
  - Sources/VeyrandiCore/Domain/Analytics/StatisticalComparisonEngine.swift
  - Sources/VeyrandiApplication/Automation/NativeAutomationCatalog.swift
  - Sources/VeyrandiApplication/Statistics
  - Sources/VeyrandiIntegrations/Statistics
  - Sources/VeyrandiApplication/Overview/NativeOverviewMonthChange.swift
  - Sources/VeyrandiPresentation/Charts/NativeOverviewFlowBands.swift
  - Sources/VeyrandiUI/CashFlowCharts
  - Sources/VeyrandiUI/CashFlow/NativeOverviewMonthAnswers.swift
  - Sources/VeyrandiUI/CashFlow/NativeOverviewMonthChangePage.swift
  - Sources/VeyrandiUI/Catalog/PayeesAndRules/NativePayeeRuleList.swift
  - Sources/VeyrandiUI/Catalog/PayeesAndRules/NativeRulePassage.swift
  - Sources/VeyrandiUI/Catalog/PayeesAndRules/NativeRuleRow.swift
  - Sources/VeyrandiUI/Catalog/PayeesAndRules/NativeRuleSummary.swift
  - Sources/VeyrandiUI/Catalog/PayeesAndRules/NativeRuleThread.swift
  - Sources/VeyrandiUI/Catalog/NativeCatalogList.swift
  - Sources/VeyrandiUI/Marks/NativeCatalogPalette.swift
  - Sources/VeyrandiUI/Preferences/NativePersonalFactsHub.swift
  - Sources/VeyrandiUI/Preferences/NativeLifeLine.swift
  - Sources/VeyrandiUI/Automation/NativeConnectionsPage.swift
  - Sources/VeyrandiUI/Automation/NativeChannelMap.swift
  - Widgets/SurfaceSample.swift
---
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
A dashboard block kind SHALL be one of cash flow, accounts, upcoming payments, categories, context, insights, capital, plans, budget, subscriptions, goals, debt, week, top spending, net worth, liabilities, assets or day count. A dashboard layout SHALL hold at most one block per kind and SHALL identify a block by its kind. An empty layout and a layout with every block hidden SHALL be valid. The initial native arrangement SHALL be cash flow, week, top spending, net worth, liabilities, assets, goals, accounts, upcoming payments, categories, context and insights. The day count block SHALL NOT be in the initial arrangement; the `life-time-estimate` capability states when Overview adds it and when the person can add it.

#### Scenario: Duplicate kind
- **WHEN** a layout holds two blocks of the kind accounts
- **THEN** construction fails with a duplicate identity error

#### Scenario: Default arrangement
- **WHEN** a person first opens Overview in a space
- **THEN** the twelve initial blocks appear in the stated order, and each of the six tiles can be hidden or moved independently

#### Scenario: Day count kind
- **WHEN** a person with no life-time profile first opens Overview in a space
- **THEN** the layout holds no day count block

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

### Requirement: Connection privacy and recovery
Every connection family surface SHALL obey hidden amounts and current-space roles. Secrets and raw provider data SHALL NOT appear in logs, diagnostics or report rows. Failed/stale writes SHALL preserve entered values and prior state.

#### Scenario: Access changes before acceptance
- **WHEN** a current-book reader role replaces writer access after review
- **THEN** applying the batch changes no actual, binding, grant or delivery

### Requirement: Executable provider outcome recovery and ledger reconciliation
Action results SHALL use stable request identity and source-scoped provider references. Pending/confirmed results SHALL have a provider reference; confirmed financial results SHALL retain source evidence before ledger linking. Unknown or pending outcomes SHALL resolve the original identity before retry. Repeated callbacks, status checks and proved feed matches SHALL not duplicate an economic effect. Failed/cancelled/handoff states SHALL not mark paid. Exchange linking SHALL preserve both actual amounts and fees.

#### Scenario: Unknown after provider accepted
- **WHEN** the provider accepted a request but its response is unknown
- **THEN** no paid actual or blind retry is offered
- **AND** resolving the original receipt reveals one outcome that can be matched to one accepted event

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

### Requirement: Ambiguous hidden account context needs explicit reveal
Native analysis SHALL require an explicit reveal before selecting, reviewing or generating a hidden account context whose selected currency has multiple active account units. The gate SHALL use the full accepted source read, not partial reviewed facts or retained history. It SHALL preserve selected identities, captured reviews, consent and history. One-account and distinct-currency hidden contexts SHALL remain usable. Reveal SHALL use the existing Hide amounts action and SHALL NOT dispatch a model or imply new consent.

#### Scenario: Two accepted EUR accounts while hidden
- **WHEN** two active EUR account units exist and amounts are hidden
- **THEN** neither ambiguous choice can be selected and a clear Show account details action reveals their actual names before selection

#### Scenario: Hide an already reviewed ambiguous context
- **WHEN** one EUR unit from a two-EUR source has already been reviewed and hidden mode is enabled
- **THEN** generation is blocked without clearing the original review or retained history until an explicit reveal

#### Scenario: Unambiguous hidden context
- **WHEN** a hidden source has one active unit per currency
- **THEN** selection, review and generation remain available with the existing explicit consent

### Requirement: A changed disclosure basis fails visibly without replacing the original
The native analysis Session SHALL keep the exact source-basis and selected-unit guards. A source-generation mismatch during Review or Generate SHALL publish a stale-review failure. A source store, principal or access mismatch during Generate SHALL publish an access-changed failure. Rejected generation SHALL preserve the original prepared request and retained history, and SHALL NOT invoke the model or write history. Busy and hidden-ambiguity guards SHALL remain unchanged.

#### Scenario: Accepted financial write after account review
- **WHEN** an actual accepted command advances the source after Review and Generate receives its current disclosure basis
- **THEN** Generate returns a visible stale-review failure without dispatch, while preserving the original prepared request and history

#### Scenario: Source changes between captured disclosure and preparation
- **WHEN** Review captures one disclosure basis and service preparation returns a different source generation
- **THEN** the Session publishes a stale-review failure without publishing mismatched prepared facts or dispatching the model

#### Scenario: Source authority changes after review
- **WHEN** Generate receives a different source store, principal or access revision
- **THEN** it publishes an access-changed failure and preserves the original prepared request and history without model dispatch

### Requirement: Read-only analysis text meets contrast floors
Meaningful regular-text analysis dates, currency, device-only disclosure, model metadata and authority captions SHALL meet DESIGN.md normal text contrast floors. Semantic primary text SHALL be used when a default secondary role fails the observed floor. This SHALL NOT alter model routing, data consent, or control tint.

#### Scenario: Light read-only facts and authority
- **WHEN** account facts and readiness metadata are rendered in light appearance
- **THEN** the actual foreground/background pixels of meaningful regular text meet at least 4.5:1 contrast

### Requirement: Account facts header meets regular-text contrast
The native Account facts delivery/history header SHALL meet at least 4.5:1 in normal light appearance. Semantic primary text SHALL correct an observed secondary-header failure without adding a duplicate row, changing header typography or overriding child identifiers.

#### Scenario: Retained history facts header
- **WHEN** a saved summary is opened from history
- **THEN** the single Account facts header identified by native.analysis.history.detail meets the actual regular-text contrast floor

### Requirement: History details have one financial facts section
Native history details SHALL render one financial facts section without a separate marker-only row. The retained detail identifier SHALL identify the actual delivery header without overriding child identifiers.

#### Scenario: Open a retained summary
- **WHEN** a saved account summary is opened from history
- **THEN** Account facts appears once as the section header and the existing detail route remains testable

### Requirement: Retained run timestamps distinguish requests within one minute
Native analysis history SHALL show captured timestamps with seconds in the person's locale. It SHALL preserve the original captured instant and SHALL NOT infer request identity from a minute-only label.

#### Scenario: Two completed summaries in one minute
- **WHEN** two separately approved summaries are retained at different seconds within one minute
- **THEN** their visible and accessible history timestamps differ while their original run identities and facts remain unchanged

### Requirement: Explicit next request preserves completed history
After a request finishes, native UI SHALL offer an explicit new request. This action SHALL clear transient review, delivery, failure and consent and SHALL preserve original history. It SHALL NOT dispatch a model or repeat an accepted request. It SHALL reject a reset while loading or generating.

#### Scenario: Request again after a completed summary
- **WHEN** a person chooses a new request after a saved summary
- **THEN** account context is available with fresh affirmative consent required, original history remains, and no model dispatch occurs until a separately reviewed request is confirmed

#### Scenario: Generating request cannot reset
- **WHEN** a request is still loading or generating
- **THEN** the reset does not discard or replace that original attempt

#### Scenario: Final history save is unresolved
- **WHEN** a completed result has not been saved to history
- **THEN** the new-request action is unavailable and the original result remains available for history recovery

### Requirement: Native analysis identity obeys display privacy
Native account context, reviewed facts, completed results and history SHALL mask freeform account names before visible and accessible presentation when amounts are hidden. Visible presentation SHALL preserve names exactly.

#### Scenario: Financial text in an account name
- **WHEN** an account name contains an amount or direction and hidden mode is enabled
- **THEN** context and fact presentation use a neutral localized account label without exposing the original name or modifying stored facts

### Requirement: Notification editor recovers from initial load failure
The native Settings boundary SHALL preserve accepted identities and local input while providing this recovery and privacy behavior.

#### Scenario: Initial retry enables accepted fields
- **WHEN** initial notification loading fails and Check again later reads accepted preferences
- **THEN** the editor initializes the exact accepted time and zone and enables its controls
- **AND** reading or retrying does not save preferences or schedule a notification

#### Scenario: Rechecking preserves local edits
- **WHEN** an initialized editor has changed local time or zone and a status refresh completes
- **THEN** those local fields remain unchanged until explicit Save
- **AND** the accepted preferences remain distinct from the local input

### Requirement: Native category and tag management
The app SHALL let the person create, edit, archive and restore categories and tags of the current space. Category parent, order and income/expense applicability SHALL be explicit. Edits SHALL retain identities and validate hierarchy and existing classifications. Blank names and invalid scope SHALL fail without a partial write.

#### Scenario: Retained category and tag
- **WHEN** a person creates a category and tag, renames them and restarts
- **THEN** Settings shows the accepted names and states with the same identities
- **AND** an archived category is not offered for a new record and historical classification remains valid

#### Scenario: Category order
- **WHEN** a person reorders categories and restarts
- **THEN** Settings and the entry picker retain the same accepted order

#### Scenario: Category icon
- **WHEN** a person opens the icon page of the category editor on iPhone or iPad
- **THEN** the tag is first, the other icons are in groups by subject, and the page opens at the selected icon
- **AND** a choice closes the page, and the editor shows the new icon and its name

#### Scenario: Read the use of categories
- **WHEN** the book has records in some categories and the person opens Categories and tags
- **THEN** each category row shows its icon in its color and the number of its records, and a strip shows the share of records of each used category in the order of the list
- **AND** a saved change of the order or of a color moves the strip one time when the sheet is closed

#### Scenario: Read the categories with amounts hidden
- **WHEN** amounts are hidden
- **THEN** the strip is an empty track with the text that amounts are hidden, and the rows show the neutral mark

#### Scenario: Save in place
- **WHEN** a person saves a category, tag, payee or template form
- **THEN** its fields and actions stay in place, accept no input, and the form closes after the save, also after a second save from the review
- **AND** the review with Save and Keep editing appears only when the save does not finish

#### Scenario: Failed or stale edit
- **WHEN** saving fails or the accepted source changes after review
- **THEN** no partial catalog or financial change is accepted and the reviewed operation remains recoverable

#### Scenario: Consecutive catalog input completion
- **WHEN** a person saves a category, opens a tag editor and selects Done after typing its name
- **THEN** Done ends the active editor input without saving, and Review remains available

### Requirement: Native payees and classification rules
The app SHALL manage scoped payees and ranked rules. Only active rules SHALL affect new draft suggestions. Lower rank SHALL win; equal-rank contradictory categories SHALL require a person choice. Rules SHALL NOT change accepted history without a separate explicit command.

Native rule conditions SHALL use account, currency, payee, purpose and payee-text conditions. The native purpose picker and preparation SHALL accept only expense, income and transfer principal, which the current manual entry can match. A text condition SHALL search the current payee name without case or accent sensitivity. An account action SHALL name one scoped account unit and its currency. Compatible tag actions SHALL merge and report exclusion SHALL use OR. Contradictory account units at equal rank SHALL require a person choice. A person SHALL inspect and accept suggested defaults before they enter a new record. Tags SHALL be retained as typed event links without another financial movement.

#### Scenario: Reachable record types
- **WHEN** a person prepares a rule for expense, income or transfer principal
- **THEN** the matching new manual draft can receive its suggested action
- **AND** a purpose that the manual entry cannot match is not offered or accepted by native rule preparation

#### Scenario: Complete account in native review
- **WHEN** a person reviews a rule at an accessibility text size
- **THEN** the review shows the full selected account name and currency without an ellipsis
- **AND** no rule or financial record is saved before explicit Save

#### Scenario: Account action and currency
- **WHEN** a person accepts a rule that selects another currency
- **THEN** the draft selects the specified account unit and clears its raw amount, received amount, fee and conversion rate for fresh input
- **AND** no rate, conversion or financial effect is inferred

#### Scenario: Rule in a new record
- **WHEN** a new record matches an active payee rule
- **THEN** the draft shows its category result before Save and existing records are unchanged

#### Scenario: Archive or conflict
- **WHEN** a matched rule is archived or equal-rank rules conflict
- **THEN** an archived rule contributes nothing and a conflict does not silently choose a category

#### Scenario: Accepted tag and exclusion defaults
- **WHEN** a person accepts suggested tags and report exclusion, reviews the record and saves it
- **THEN** restart and a new-space restore retain the tag links and exclusion
- **AND** tags add no financial movement and original metadata remains on a corrected record

### Requirement: Payees and rules page
The page SHALL show the rules before the payees, and the name of the space as the subtitle. A rule SHALL show as one thread: a mark for each condition, then a disc with the icon and the color of its category. A rule with no category SHALL show the symbol of its first result. The row SHALL state the conditions and the results in words. Active rules SHALL come first, in rank order. An archived rule SHALL have a dashed thread, an empty disc and the word Archived. A payee SHALL show the letters of its name and the categories of the active rules that name it or match its name: three at most, then a count of the others.

A tap on a rule SHALL open its conditions, results, rank and Edit in place. A light for one record SHALL then pass along the thread one time, in 0.9 s at most. The same passage SHALL play one time after a save of a rule. A first view, Reduce Motion, Low Power Mode, an archived rule and hidden amounts SHALL show the still thread. An open rule SHALL show its marks without the words, because the details below state them. At an accessibility text size, the row SHALL show each mark above its words, with no thread. While amounts are hidden, a rule SHALL show only the word Rule and neutral marks, and a tap SHALL open the editor, which offers to show amounts. A payee SHALL then keep its name with the digits masked, as other names do, SHALL show no categories, and a search SHALL match only the masked name.

#### Scenario: No payees and no rules
- **WHEN** a person opens the page of a space with no payees and no rules
- **THEN** an empty thread from Payee to Category offers Add a rule in place, and an empty mark offers Add a payee in place
- **AND** VoiceOver reads each word that the empty thread shows

#### Scenario: Save a rule
- **WHEN** a person saves a rule and closes the editor
- **THEN** the list moves to that rule and the light of one record passes its conditions, takes the color of the category and fills the disc
- **AND** Cancel plays nothing

#### Scenario: Open a rule
- **WHEN** a person taps a closed rule
- **THEN** the rule opens in place and the light of its record passes one time
- **AND** a second tap closes the rule with no passage

#### Scenario: Many payees and rules
- **WHEN** a person opens the page of a space that has more than 12 payees and rules together
- **THEN** the page offers a search of payee names and of the words of the rules
- **AND** Add a payee stays below the payees, which keep the order of their names
- **AND** a search with no match says No matching payees or rules, and a section with no match does not show

### Requirement: Native reusable entry templates
The app SHALL manage named scoped templates and open a selected active template as an editable unsaved record with today's date and new operation identity. Archived or unavailable references SHALL require correction before saving. Selecting a template SHALL NOT commit financial effects.

A native template SHALL retain expense or income type, currency, optional account, category, tags, note and amount. Currency SHALL remain explicit when the amount is absent. Explicit entry preferences SHALL precede template defaults. A preferred account with a different currency SHALL NOT reinterpret a template amount; the draft SHALL require fresh monetary input and retain the original template context for inspection.

The Templates page SHALL show each active template as the record that it makes: the category mark, the name, the signed amount, the payee, the category and the account. An amount, an account or a category that the template does not fill SHALL stay an open dashed line, and VoiceOver SHALL read an open amount as its currency and "Not set". While amounts are hidden, the page SHALL NOT show the record type of a template. The last row of a writable list SHALL be a blank record that adds a template. Archived templates SHALL have their own section. The page SHALL name the current space below its title. While the space has no template, the page SHALL offer the recent distinct expenses and incomes of the entry form as sources. A recent record SHALL open the template form with its values and SHALL NOT save a template or a financial record.

#### Scenario: First template from a recent record
- **WHEN** a space has records and no template, and the person selects a recent record on the Templates page
- **THEN** the template form opens with the type, account, category, note and amount of that record and an empty name
- **AND** after Save the list shows the template in place of the recent records, and a blank record stays below it

#### Scenario: A template gets its fields
- **WHEN** the template form closes after a new or changed template is saved
- **THEN** the dashed lines of the fields close and the values appear on them one time
- **AND** the opening of a page or a canceled form plays nothing
- **AND** VoiceOver has the final values from the start, and Reduce Motion shows them with a short fade

#### Scenario: Reuse after restart
- **WHEN** a person saves a template, restarts and selects it
- **THEN** a new editable draft retains its defaults and no ledger event exists until Save

#### Scenario: Optional amount and currency context
- **WHEN** a person saves a template without an amount and restarts
- **THEN** its selected currency remains available for editing and reuse
- **AND** choosing an account in a different currency clears incompatible raw monetary inputs instead of converting or relabeling them

#### Scenario: Focused template input
- **WHEN** a person edits template text with the keyboard open
- **THEN** the form keeps the complete active raw input above the keyboard and its Done action and presents Review after input ends
- **AND** Done retains the raw input without saving a template or a financial record

#### Scenario: Preference read failure before template use
- **WHEN** current entry preferences cannot be read while opening a template
- **THEN** no draft is created from cached preferences
- **AND** Retry retains the selected template and opens it after the current preferences are read

### Requirement: Visible native entry save failure
The shared manual/template entry form SHALL show save-problem feedback within its visible form viewport without a manual scroll. It SHALL retain raw input and the original reviewed operation. Retry, correction or discard SHALL respect that operation's acceptance status. A known rejected Save SHALL NOT report success or change accepted money.

#### Scenario: Failed Save with catalog fields
- **WHEN** a prepared entry has a known read-only save failure at a normal or accessibility text size
- **THEN** its complete failure message is visible above the action controls
- **AND** explicit discard removes that original draft and unfinished operation after restart while accepted cash remains unchanged

### Requirement: Native scoped Settings navigation
Settings SHALL group working commands by current space, person in the space and person across spaces. Catalog, defaults, appearance, privacy, interface, notification and local-data pages SHALL open inside its own navigation stack. Back SHALL return to Settings. Hidden mode SHALL mask saved private catalog content.

The entry-mode page SHALL change only the person-wide mode. The default-account page SHALL change only the current space's account preference. Each save SHALL retain unrelated preference fields and use the current revision boundary; a stale save SHALL fail without overwriting another scope.

#### Scenario: Catalog page and Back
- **WHEN** a person opens Categories and tags from current-space Settings and returns
- **THEN** the same Settings stack and current space remain selected

#### Scenario: Independent preference scopes
- **WHEN** a person saves a default account in one space and then changes entry mode
- **THEN** the account choice remains attached to that space and all other space choices remain unchanged
- **AND** a stale page cannot overwrite a newer preference revision

### Requirement: Investment input completion during native integration
Investment creation and opening correction SHALL provide one native Done action while an input is focused. Done SHALL end input without saving or changing raw values. Save, review, acceptance status and retained recovery SHALL keep their existing authority.

#### Scenario: Complete original Investment correction and recovery
- **WHEN** a holding with quantity 10, cost 100 and ownership 50 percent is corrected to quantity 12 and cost 0.0001
- **THEN** input completion, review, Save and restart finish without a stalled keyboard-toolbar transition
- **AND** exact corrected facts and ownership remain attached to the single holding while cash remains 500
- **AND** a real failed save retains its original review and can finish after restart without a duplicate operation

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

### Requirement: Separate first-launch demonstration space

On a fresh installation the app SHALL first show one welcome screen with two choices: Start with my data and Try an example. The app MUST NOT make the example before the person selects it. Start with my data SHALL open the [first setup](first-setup.md). Try an example SHALL open the complete Overview in a separate durable demonstration space labeled Example data, and Start with my data there SHALL leave the demonstration namespace and open the same setup, not the welcome. The app SHALL keep the choice, and the welcome SHALL NOT show after it. The welcome SHALL have one page and SHALL NOT ask for an account or a permission. Existing personal data SHALL open normally with no welcome and MUST NOT be replaced, seeded or deleted.

#### Scenario: First launch
- **WHEN** a new user opens the app
- **THEN** the welcome shows with both choices, and no tab bar, example, or other form shows
- **AND** no example store exists on the device

#### Scenario: Relaunch before a choice
- **WHEN** the user closes the app on the welcome and opens it again
- **THEN** the welcome shows again

#### Scenario: Start with own data
- **WHEN** the user chooses Start with my data on the welcome
- **THEN** the personal setup opens, and a relaunch opens the setup and not the welcome

#### Scenario: Try the example
- **WHEN** the user chooses Try an example on the welcome
- **THEN** the example Overview opens with the example notice, and a relaunch opens the example and not the welcome

#### Scenario: Explore and start personal recording
- **WHEN** a new user opens the example, explores Overview and chooses Start with my data
- **THEN** examples remain isolated, personal setup contains no example transactions, and a relaunch preserves the selected personal path

#### Scenario: Welcome at the largest text size
- **WHEN** the welcome shows at the largest accessibility text size in Russian
- **THEN** the name, the sentence, and both choices are complete, and the user can reach each choice

#### Scenario: Leave the example at the largest size
- **WHEN** Overview shows the example in Russian at the largest accessibility text size and the user opens Example data
- **THEN** its menu shows Start with my data, and the user can choose it

#### Scenario: Leave an empty replacement example book
- **WHEN** a user replaces the example book and reaches first-account setup before adding an account
- **THEN** Example data and Start with my data remain available, and that action opens personal setup and preserves the personal choice after relaunch

#### Scenario: Leave while example notification work is pending
- **WHEN** a user starts personal recording while an example reminder operation is still pending
- **THEN** the example notification service stops accepting work, drains its accepted operation, and removes its owned reminder before personal recording opens
- **AND** personal notification preferences and requests remain unchanged

#### Scenario: Existing personal installation
- **WHEN** the user already has a local financial store
- **THEN** the app opens that data and does not seed examples into it

### Requirement: Shared synthetic dataset for demonstration and tests

One shared synthetic dataset SHALL supply the demonstration and explicit test
fixtures through the real accepted storage and calculation paths. The fixture
date SHALL be explicit, and examples MUST NOT appear as the person's financial
records. The dataset SHALL contain at least two complete months before the month of
the fixture date. A test fixture SHALL use 24 September 2026. A demonstration that a person opens SHALL use the latest 24th of a month that is over in each time zone at the time when the app makes the demonstration, so that no time of the demonstration is later than the real time. The app SHALL keep that date for the life of the demonstration, also when it completes an interrupted preparation. All dates of the dataset SHALL move by the same number of months, and a day that a month does not have SHALL become the last day of that month.

#### Scenario: Make the example on another date
- **WHEN** a person opens a new example on 2 January 2027
- **THEN** the example shows 24 December 2026 as its day, December 2026 as its current month, and October and November as complete months
- **AND** each month has the same income, spending, and month-end totals as in the test fixture

#### Scenario: Make the example on the 24th
- **WHEN** a person opens a new example on 24 December 2026
- **THEN** the example shows 24 November 2026 as its day, and each edit of its records saves

#### Scenario: Keep the date of the example
- **WHEN** the person opens the same example again in a later month
- **THEN** the example keeps its day and its records

#### Scenario: New date after a reset
- **WHEN** the person resets the example in a later month
- **THEN** the fresh example takes its day from the time of the reset

#### Scenario: Compare with complete earlier months
- **WHEN** a person selects July or August 2026 in the example book with the fixture date, or compares September with the days before it
- **THEN** each earlier month has income and usual expenses, and its category totals differ from the other months
- **AND** the net worth of each month end from June agrees with the records and the fund price of that day

#### Scenario: Replace the designated example book
- **WHEN** the user replaces the designated example book with another local book inside the demonstration namespace, records an ordinary dated opening balance and expense, and relaunches
- **THEN** Example data and Start with my data remain available, the replacement book uses the actual current month and valuation clock, and its Difference reflects its accepted expense rather than the original example's fixed reference date
- **AND** the designated original example book retains its saved date, and personal namespaces remain unchanged

### Requirement: Native Overview accepted financial projection

Overview SHALL derive every financial figure from a same-generation accepted
read, explicit dates, currency and rates. Transfers SHALL not become income or
expense. Refunds SHALL reduce recorded expense under the report contract.
Missing opening balances, rates or prices SHALL produce qualified or unavailable
totals rather than fabricated zeroes. Correcting a source SHALL refresh the
affected projection.

#### Scenario: Exact daily and category totals
- **WHEN** an accepted EUR ledger has income 1000, expenses 20 and 30, a refund of 5 and a transfer of 100
- **THEN** Overview shows income 1000, net expense 45 and Difference 955, and its day and category details identify the contributing records without the transfer principal

#### Scenario: Missing conversion
- **WHEN** a selected total needs a missing exchange rate
- **THEN** it is incomplete or unavailable and original-currency source rows remain inspectable

#### Scenario: Nonreporting cash change is not valuation
- **WHEN** an accepted account movement changes net worth but is excluded from reports or is a reconciliation adjustment
- **THEN** balances and net-worth change include it, report exclusions remain intact, and an unproved cash-flow-to-net-worth bridge produces unavailable valuation attribution rather than labeling the residual as a price change

#### Scenario: Repaid credit remains in the liability aggregate comparison
- **GIVEN** EUR 600 owed at the recorded comparison basis, made up of EUR 500 and EUR 100 credit balances
- **WHEN** the second credit balance becomes an asset of EUR 50 while the first still owes EUR 500
- **THEN** current liabilities are EUR 500 and their change is EUR -100, displayed as -17 percent against the same EUR 600 basis
- **AND** the repaid owner's overpayment remains an asset and does not reduce liabilities below zero

#### Scenario: All liability owners have been repaid
- **GIVEN** EUR 600 owed at a supported recorded comparison basis
- **WHEN** every liability is repaid to zero or becomes a positive credit balance
- **THEN** current liabilities are EUR 0 and their change remains available as EUR -600 and -100 percent with the original basis date

#### Scenario: Liability change uses the first complete balance basis
- **GIVEN** a credit balance of EUR -500 on 1 September, an expense of EUR 50 that day, and a positive checking opening on 10 September
- **WHEN** Overview compares current liabilities on 24 September
- **THEN** the comparison basis is 10 September, both complete liability totals are EUR 550, and the change is EUR 0
- **AND** the earlier unknown checking balance is not treated as an absent account or a proved zero

#### Scenario: Variable upcoming subscription charge
- **WHEN** a scheduled subscription charge has a variable range around its target
- **THEN** its target amount remains qualified as an estimate in visible and spoken Overview rows, while an explicit fixed charge remains exact

#### Scenario: Goal conversion recovery
- **WHEN** a foreign-currency cash assignment cannot be valued for a goal and the user supplies an eligible dated exchange rate
- **THEN** the goal tile and goal detail recover the same exact funded and needed amounts, mark converted values as estimates, and exclude future observations

#### Scenario: Inspect unavailable values
- **WHEN** Overview has a missing or incomplete financial basis
- **THEN** affected values remain qualified, and Review unavailable values opens the affected cash flow, capital or goal sources plus Currency and rates

#### Scenario: Correction and period replacement
- **WHEN** a source is corrected or the user chooses another month
- **THEN** the screen replaces stale results and selections with figures for the new accepted basis and selected month

### Requirement: Native Overview monthly capital history

Monthly capital history SHALL use the actual historical cutoff and dated prices,
not repeat today's balance into earlier months.

#### Scenario: Historical overdraft after a positive opening
- **GIVEN** a bank opening of EUR 100 on 1 August, an expense of EUR 150 on 5 September, a card opening of EUR -500 on 10 September, and an income of EUR 100 on 20 September
- **WHEN** Overview compares liabilities on 24 September with the first complete balance basis on 10 September
- **THEN** the historical bank overdraft of EUR 50 contributes to the EUR 550 baseline, current liabilities are EUR 500, and the change is EUR -50
- **AND** the bank's current positive balance of EUR 50 remains an asset

### Requirement: Native Overview Over time and Flow charts

Over time SHALL show expense columns on one scale, a daily average, income dots,
future stubs, outlier breaks and exact selected-day values. Future days SHALL
not be selectable. Flow SHALL pool Income into category groups and Difference or
Shortfall without inventing source-income attribution. Both modes SHALL provide
equivalent lists and original-record navigation.

#### Scenario: Select and inspect a day
- **WHEN** the user selects a covered day by touch or the accessible selection control
- **THEN** the readout shows that day's exact amount and categories, Show operations opens its source records, and Clear selection restores the period readout

#### Scenario: Income on a day with a date label
- **WHEN** a day with recorded income has a date label on the axis of Over time
- **THEN** the income dot and the complete label are visible, with the label below the dot

#### Scenario: Flow in a right-to-left language
- **WHEN** Flow shows in a right-to-left language
- **THEN** Income is at the right edge, the parts are at the left edge, and one band joins Income to each part that has an amount

#### Scenario: Open the smaller categories
- **WHEN** the user taps Other in Flow
- **THEN** one page with the title "Other" shows the period, the total of the group, and the records of the group
- **AND** with hidden amounts the page shows no total

#### Scenario: Flow and an overspending period
- **WHEN** recorded expense exceeds income and the user selects Flow
- **THEN** a labeled Shortfall remains distinct from income and the exact list agrees with the financial report

#### Scenario: Fractional converted chart weights
- **WHEN** income is EUR0.02 and two separately categorized USD0.01 expenses convert at0.5 EUR per USD
- **THEN** Flow derives its geometric proportions from exact EUR0.005 category values and EUR0.01 Difference before display-money quantization
- **AND** both expense bands remain nonzero and the income source fits the200point track
- **AND** final floating-point conversion is limited to geometry and cannot change accepted amounts or exact labels
- **AND** an exactly zero category has no allocation band even when its readable row has a minimum visual marker size

#### Scenario: Safe final chart conversion
- **WHEN** an exact rational has large numerator and denominator values with a finite geometric ratio
- **THEN** conversion preserves that finite ratio without currency-minor-unit rounding or an intermediate infinity
- **AND** an unavailable or unrepresentable geometric value does not create a nonfinite frame or a claimed exact financial value

### Requirement: Native Overview blocks and details

All default blocks and available optional blocks SHALL have functional native
presentation and detail routes. Six tiles SHALL show recorded weekly spending,
weekly categories, dated net-worth change, dated liabilities, assets and the
first goal. Accounts SHALL open account detail. Upcoming SHALL show
next-fourteen-day supported obligations and future accepted records without
claiming payment.

#### Scenario: Tile source routes
- **WHEN** the user opens each tile
- **THEN** its detail shows the same amount, scope and source identities as the tile, with a route to the relevant owner or records

#### Scenario: Add an account from the scrolled dashboard
- **WHEN** the user scrolls Overview past its charts, chooses Add account and accepts a second account
- **THEN** the native account form opens without blocking the dashboard, both accounts retain distinct source identities and balances, hidden labels remain private, and a relaunch preserves the accepted accounts

### Requirement: Native Overview detail and empty routes

Category, week, day and context details SHALL open the correct scoped source
records and return to the same Overview scope. Optional capital, budget,
subscription, debt and plan blocks SHALL open relevant owner views or their real
creation route. A lack of data SHALL offer the relevant creation/input route,
not a sample fact.

#### Scenario: Empty selected period
- **WHEN** a past month has no records
- **THEN** Overview shows no weekly blocks while current accounts, assets, liabilities, goals, upcoming events and independently scoped contexts retain their actual data

#### Scenario: Closed month
- **WHEN** the selected month ended before today
- **THEN** Overview shows no Week and no Top spending tile in any arrangement, because the last week of a closed month can be one day

#### Scenario: Cash flow totals open their records
- **WHEN** the person opens Income or Spent on the Cash flow page of Overview
- **THEN** the page shows the income records or the expense and refund records of the selected period

### Requirement: Overview answers how much is left and how the month differs

The Cash flow lead of Overview SHALL show, below its hero, in the current month the amount Left of the first active expense-limit budget, the amount for each day, the reserve threads of that budget, and after it the change of Spent from the previous month. The amount for each day SHALL be the amount Left divided by the days from today to the last day of the period, today included, rounded half-even to the minor unit of the currency; an overspent budget SHALL show no amount for each day. The amount for each day SHALL show ≈ when the amount Left is converted or the division is rounded. A finger on the threads SHALL show the amount Left or Over after that day, as the Planning lead does. When the Over time chart of the Cash flow lead shows, a tap on the comparison SHALL put the spending of each day of the previous month as a shadow behind the columns of the same day numbers, scroll the chart into view when the chart is not wholly visible, and a second tap SHALL remove it; the line of the largest change SHALL then open the comparison route. Days of the previous month with no day of the same number in the selected month SHALL show no shadow. The comparison sentence states equal days only, so it SHALL NOT mention these days. A record of the previous month with no rate SHALL remove the shadow, and so SHALL a work-hours chart with no time rate yet. When the previous period has no expense and no refund, and neither period is incomplete, Overview SHALL show no comparison. An incomplete comparison SHALL stay visible. The comparison SHALL use equal days: the selected month from its first day to today, or to its last day when it ended, against the same count of first days of the previous month, cut at the end of that month. The comparison SHALL name the category with the largest change. When an income, expense, or refund of either period cannot be counted, the comparison SHALL say that it is incomplete, name each currency with no rate, and show no amount. With no budget, the place of Left SHALL offer Set a budget with no amount; in a space that the person cannot change, it SHALL say No budget. With an active budget that is not an expense limit, Overview SHALL show no Left. Hidden amounts SHALL remove the comparison and the shadow, and the Left row SHALL then show only the budget name, with no Left or Over word, no amount, and no threads.

#### Scenario: Equal days of two months
- **WHEN** today is 24 September, the person spent 30 on 24 September and 20 on 24 August
- **THEN** Overview says that 10 more was spent than in 1 to 24 August, and the largest change is the category of the 30

#### Scenario: Spending after the same day is not compared
- **WHEN** today is 24 September and the only earlier expense is on 25 August
- **THEN** Overview shows no comparison line

#### Scenario: Missing rate
- **WHEN** an income, an expense, or a refund of the selected or of the previous period has a currency with no rate
- **THEN** the comparison says that it is incomplete, names that currency, and shows no change amount

#### Scenario: No budget
- **WHEN** the selected month contains today and the book has no active budget
- **THEN** Overview offers Set a budget in the place of Left, and a past or a future month shows no Left

#### Scenario: Budget left
- **WHEN** the first active expense-limit budget has a current period
- **THEN** Overview shows its name with Left or Over, the amount, the last day of the period, and a route to the budget
- **AND** the row is above the comparison, and the words of an overspent budget have the primary text color

#### Scenario: Comparison detail
- **WHEN** the person opens the comparison line, or the line of the largest change when the Over time chart shows
- **THEN** Overview pushes the comparison route, which shows both totals for the same days and the change of each category
#### Scenario: Amount for each day
- **WHEN** 331.70 is left in a budget that ends on 30 September and today is 24 September
- **THEN** Overview shows ≈ 47.39 a day, and a finger on the threads at 20 September shows the amount Left after that day
- Test: `NativePlanningLeadTests.theLeadSharesWhatIsLeftAmongTheDaysFromTodayToTheEnd`, `NativeOverviewLeftTests.testLeftShowsEachDayReadsAnotherDayAndOpensTheSameAmount`
#### Scenario: Last month as a shadow
- **WHEN** the Over time chart shows and the person taps the comparison
- **THEN** Overview scrolls the chart into view, the columns of August stand as a shadow behind the columns of September, the comparison reads On to VoiceOver, and a second tap removes the shadow
- Test: `NativeOverviewMonthChangeTests.monthCarriesEachDayOfTheWholePreviousMonthForItsShadow`, `NativeOverviewMonthChangeTests.aRecordWithNoRateAfterTheComparedDaysRemovesTheShadow`, `NativeOverviewTests.testPopulatedDemoSourcesTilesAndContextRoutes`

### Requirement: The month comparison shows each changed category from one zero line

The comparison page SHALL show each category with a change as a row with its name, its two amounts, its signed change, and a bar, in the order of the size of the change. All bars SHALL use one scale and one zero line: an increase goes to the trailing side and a decrease goes to the leading side. A bar SHALL use the color of its category and SHALL NOT use a status color. VoiceOver SHALL read the name and the amounts, and SHALL NOT read the bar. With more than six changed categories, the page SHALL show the five largest changes and one row with the count and the exact sum of the others; a tap SHALL replace that row with the other categories. Each category row SHALL open the records of that category in the two compared periods, with one total for each period.

#### Scenario: An increase and a decrease
- **WHEN** Travel changes from 0 to 210 and Groceries changes from 420 to 350
- **THEN** Travel is above Groceries, its bar goes to the trailing side, and the Groceries bar goes to the leading side with one third of that length

#### Scenario: The same total with different categories
- **WHEN** one category is 80 higher, another is 80 lower, and the totals are equal
- **THEN** the page says that the person spent the same and shows the two categories

#### Scenario: Nine changed categories
- **WHEN** nine categories have a change
- **THEN** the page shows five categories and one row for four more categories, and the exact changes of these rows add up to the change of the total

#### Scenario: A category that stopped
- **WHEN** a category has expenses in the previous period and no records in the selected period
- **THEN** its row opens the records of the previous period and shows a total of 0 for the selected period

### Requirement: Durable native Overview content

A trip and an event SHALL be one object with a name, dates, a budget, linked
records and an optional shared balance. The object SHALL have no type. A
relocation, a repair and other future costs SHALL be spending plans and SHALL
not be offered as a trip or event. The object, its selected linked event
identities and work-equivalent inputs SHALL be durable and scoped to their local
person and space. The Planning More menu, the Plan ahead entries and the Trips
and events list SHALL each offer New trip or event. A new trip or event SHALL
start with the reporting currency, and its end date SHALL not come before its
start date. Newly added trip links SHALL accept only existing permitted events in
that space and SHALL not change ledger balances. Work equivalents SHALL use
explicit purchase price, net earnings, paid hours and period through exact Core
calculations. Inputs and missing basis SHALL remain inspectable.

#### Scenario: Trip creation and linked expense
- **WHEN** a user creates a trip, links accepted expenses and relaunches
- **THEN** its dates, budget and links remain, its recorded cost agrees with those events, and the account balances are unchanged by the links

#### Scenario: Create a trip from Planning
- **WHEN** a user selects New trip or event in the Planning More menu, enters a name and a budget, and saves
- **THEN** the trip shows in Trips and events with those values, and no spending plan is made

#### Scenario: Find a second trip from Planning
- **WHEN** the book has one open trip and a user creates another trip from Planning
- **THEN** Planning shows a Trips and events row under the trip card, and the list it opens shows both trips

#### Scenario: Close an unchanged trip form
- **WHEN** a user opens New trip or event and closes it with no change
- **THEN** the form closes with no question, and a form with a change asks before it discards the values

#### Scenario: Linked records outside the trip expense
- **WHEN** a trip links an accepted expense dated after today, or one excluded from reports
- **THEN** the recorded expense counts only the reported records, and the trip card and detail state that later-dated and excluded records are not counted

#### Scenario: Earnings equivalent
- **WHEN** the user supplies a purchase price of EUR 100, net earnings EUR 1000 and 160 paid hours for the stated period
- **THEN** the insight is 16 work hours, labels its basis, and survives relaunch

#### Scenario: Reject a newly added unavailable link
- **WHEN** the user retains an old unavailable link and also adds a missing, trashed, or wrong-space record identity
- **THEN** the new link is rejected, accepted trip data remains unchanged, and the proposed editor input remains available for correction

### Requirement: Retained Overview links and failed writes

Previously accepted link identities MAY remain when their records are later
trashed or unavailable; retaining those identities SHALL not block edits, close,
or reopen. Their missing financial basis SHALL remain unavailable, and all
writes SHALL still require the current owner, space, and accepted revision.
Create, edit, link and remove actions SHALL be available; failed storage SHALL
retain the editor and SHALL not claim success.

#### Scenario: Edit a trip with a retained unavailable link
- **WHEN** an accepted linked record is later trashed or unavailable, and the user changes the trip title or budget, closes it, or reopens it while retaining that link identity
- **THEN** the trip changes are saved against the current revision, the link remains inspectable as unavailable, its recorded cost stays incomplete, and the edit makes no financial write

#### Scenario: Wrong space or failed save
- **WHEN** a link names an event from another space, or durable saving fails
- **THEN** it is rejected, accepted data stays unchanged and entered values remain available for correction or retry

### Requirement: Durable native Overview customization

Overview SHALL keep block visibility, order and chart mode per person and space.
Customize SHALL use an ordered native list with On the dashboard, Hidden and Add
blocks, Cancel and Done. Drag, menu and accessibility movement SHALL have
equivalent outcomes. An all-hidden dashboard SHALL provide Customize. Layout
preferences SHALL not change financial data.

#### Scenario: Save and relaunch
- **WHEN** a user hides a block, moves another and confirms Done, then relaunches
- **THEN** the same space restores that arrangement and another space keeps its own preferences

#### Scenario: Initial arrangement is still loading
- **WHEN** Customize opens before its first accepted arrangement is available
- **THEN** block editing and Done remain disabled until the initial draft is ready, while Cancel and recovery stay available

### Requirement: Overview customization saves durably

Cancel SHALL preserve accepted preferences. Done SHALL report success only after
durable storage. Concurrent stale edits SHALL not overwrite a newer accepted
revision.

#### Scenario: Cancel or stale revision
- **WHEN** the user cancels edits or saves against an outdated revision
- **THEN** the previous or newer accepted arrangement remains, and a rejected save retains the draft with recovery

#### Scenario: Repeated trip-link conflict review
- **WHEN** a trip editor preserves a concurrent link during explicit conflict review, the user unlinks that record, and another unrelated change causes a second conflict
- **THEN** the next explicit review preserves additions since the last reviewed revision and keeps the user's unlink

### Requirement: Native Overview accessible private presentation

Overview and its details SHALL support the languages of F-083, Dynamic Type, iPad widths, native
keyboard and accessible alternatives to chart gestures and drag. Reduce Motion
SHALL preserve final state without overshoot. Financial data SHALL remain local;
no new permission or network route is needed.

#### Scenario: Return from privacy settings at a scrolled account section
- **WHEN** the user scrolls to Accounts, hides amounts in Settings and returns to Overview
- **THEN** navigation remains responsive, distinct account rows retain their identities and original balances stay hidden until explicitly revealed

#### Scenario: Russian accessibility size on iPad
- **WHEN** Overview uses Russian, an accessibility text size and a narrow iPad window
- **THEN** tiles use readable full-width rows, amounts and titles remain complete, and every required route remains reachable

#### Scenario: Accessibility layout keeps the result before secondary example controls
- **GIVEN** a labelled example book at an accessibility text size
- **WHEN** Overview is opened
- **THEN** the example identity and date remain visible, its exact Start with my data action remains available in the notice or in the control that the notice opens, and financial text keeps the selected Dynamic Type size
- **AND** hidden chart geometry is compact and independent of text scaling, with equal neutral marks and safe day selection controls

#### Scenario: Current accessibility chart and row defaults
- **WHEN** Overview uses an accessibility text size
- **THEN** Over time and Flow are vertical native choices with an explicit selected state and the same persisted mode across relaunch
- **AND** daily and tile charts omit axis ticks and labels, the daily average capsule is absent, and an outlier callout scales at about half the body size
- **AND** an Upcoming row places its amount below its descriptive text
- **AND** work-input copy identifies the viewing person's own supplied earnings and hours without claiming automatic job data
- **AND** week tiles state the actual covered date interval from their projection

#### Scenario: Daily average has a meaningful accessible name
- **WHEN** an unselected period has an exact zero daily average
- **THEN** its spoken element combines the localized Daily average role with the unchanged formatted value
- **AND** the selected-day amount retains its own identifier and exact value

#### Scenario: Overview More includes its working customization command
- **WHEN** the user opens More on Overview
- **THEN** Hide amounts or Show amounts is first and Customize Overview is second
- **AND** the other roots retain their existing single privacy command

#### Scenario: Opening correction reports a failed save beside its action
- **WHEN** a reviewed investment opening correction receives a known save failure
- **THEN** the unchanged failure message and Review again action are visible beside Save without scrolling
- **AND** the original and corrected facts, retained command and exact amounts remain available

### Requirement: Hidden Overview amounts and share rounding

Hidden mode SHALL remove amounts, category-derived labels, shares, directions
and chart marks from both visible and spoken output while keeping safe tracks
and dates. Compact shares SHALL sum to 100 and full category shares to 100.00 by
largest remainder, with spoken values equal to shown values.

#### Scenario: Hidden details and charts
- **WHEN** Hide amounts is enabled on a populated dashboard and the user opens details
- **THEN** neither dashboard nor detail accessibility text exposes an amount, share, rank or financial direction, and controls remain usable

### Requirement: Local restore input completion preserves recovery authority

The native local-restore view SHALL expose one localized native Done confirmation action only while its existing recovery-code SecureField is focused. The whole target SHALL be at least44 by44 points, enabled, hittable and show its complete label. Done SHALL clear only that focus and dismiss the keyboard without changing raw code, preparing a restore or granting disclosure. The view SHALL NOT contribute a keyboard toolbar host.

#### Scenario: Recovery code completion precedes review

- **WHEN** a person activates Done during recovery-code input
- **THEN** the keyboard and input Done disappear while the entered code, selected source, destination name and original pending identity remain unchanged
- **AND** the original Review eligibility and resume-versus-prepare authority still decide whether an operation may start
- **AND** the complete original before-Save restore/discard assertions, empty SDK runtime-warning array and own-device cleanup are required for qualification

#### Scenario: File choice and revoked disclosure

- **WHEN** recovery code is not focused, including file choice, or disclosure is revoked
- **THEN** Restore contributes no input Done or keyboard toolbar host
- **AND** original importer cancellation, retained preparation, retry/discard and busy predicates remain unchanged
- **AND** loss of disclosure, disappearance, successful review and discard retain their original recovery-code wiping rules

#### Scenario: Cold system file destination readiness precedes Restore

- **WHEN** the existing backup export requests a native system file destination and its remote service has not started
- **THEN** the fixture waits at most60seconds for the actual system Save action after the original export action
- **AND** expiry still fails without another tap, retry, substitute destination or delivery claim
- **AND** the original On My iPhone, verified file delivery and Restore assertions remain required
- **AND** application-action and code Done waits remain ten seconds and the whole method retains its600-second bound

#### Scenario: Existing Restore journey qualifies Done without secret artifacts

- **WHEN** the original complete Restore journey has entered the real recovery code and is ready for its existing single Done activation
- **THEN** it captures only the original native Done bar, checks one complete Done label and a clear enabled44-by44 target, and activates Done once
- **AND** the original keyboard/Done disappearance predicate remains required while Boolean comparisons retain the secure field value and destination without printing recovery text
- **AND** the same input route remains without prepared or saved acknowledgement until the original explicit Review
- **AND** no full-window image, full AX tree or plaintext recovery-code diagnostic is added
- **AND** actual verified delivery, review, failed retention, discard, financial relaunch facts and all existing timeout bounds remain required

### Requirement: Warning-free native manual input accessory
The native manual-entry numeric input completion area SHALL complete input without invalid-frame runtime warnings. Done SHALL dismiss the keyboard without changing raw input or saving. Existing Save eligibility, draft decisions, privacy and native actionability requirements SHALL remain enforced.

#### Scenario: Incomplete numeric input completion without layout warnings
- **WHEN** the user types incomplete English amount `12.` and activates the native Done action once
- **THEN** the keyboard disappears and the exact raw amount remains `12.`
- **AND** Save remains unavailable and Keep editing retains the unfinished entry
- **AND** only explicit Discard removes the unfinished draft
- **AND** the original native flow produces no SDK runtime warnings

#### Scenario: Native completion action preservation
- **WHEN** numeric input has focus on an owned iPad test device
- **THEN** the existing native Done action remains enabled, hittable and visible with its existing identifier
- **AND** existing actionability and touch-target assertions remain enforced without coordinate fallback or retries

#### Scenario: Adaptive focused input actions
- **WHEN** an entry field has focus at ordinary or accessibility text sizes
- **THEN** one localized Done action and the existing Save action remain visible in one native action area
- **AND** compact height with field focus uses native navigation confirmation actions without a duplicate bottom action area
- **AND** other layouts retain the ordinary action row or regular-height accessibility stack
- **AND** controls have complete readable labels and hit regions of at least 44 by 44 points
- **AND** Done only ends focus and never changes raw input, saves or discards the entry
- **WHEN** focus ends
- **THEN** Done disappears and the existing Save area remains available under its unchanged eligibility rules

#### Scenario: Russian largest input actions through rotation
- **WHEN** the user opens a real manual entry at the largest Russian text size and types incomplete raw amount `12,`
- **AND** the focused form is shown in portrait and then landscape on iPhone or iPad
- **THEN** one localized Done and one localized Save remain complete and non-overlapping, either in the native navigation bar or in its form-owned bottom area
- **AND** both targets remain at least 44 by 44 points and clear the actual keyboard and system input assistant
- **AND** native navigation actions do not overlap the existing Cancel or Choose method controls
- **AND** the complete focused field and its separate visible caption remain below native navigation and above any bottom action area or keyboard UI without changing focus or raw input
- **AND** one ordinary Done activation in each pose dismisses the keyboard and removes Done while retaining exact `12,`, the unfinished form and unavailable Save
- **AND** no record is saved by Done

#### Scenario: Focus survives adaptive row direction changes
- **WHEN** a focused manual amount row changes between compact height and regular-height compact-width accessibility layout
- **THEN** its keyboard remains available without another field activation or a new focus assignment
- **AND** its exact raw input, separate readable caption and unchanged native input completion remain available

### Requirement: Reviewable no transactions state
An empty ledger SHALL name its selected scope and provide Add or supported import; the first accepted record SHALL open detail and correction in its own book.

#### Scenario: No transactions boundary
- **WHEN** the first expense is saved into an empty personal or shared book
- **THEN** its balance and detail agree, and correction does not leak into another book

### Requirement: Reviewable missing comparison inputs state
A work equivalent SHALL name missing or incompatible pay/hour inputs and open optional setup. Selected dated jobs SHALL state net/gross, currency and reference hours without inferring missing values.

#### Scenario: Missing comparison inputs boundary
- **WHEN** a selected job lacks eligible hours or currency alignment
- **THEN** the equivalent is unavailable with the exact missing basis and an actionable setup route

### Requirement: Reviewable unsupported or stale statistics state
Statistical eligibility, rights, retrieval and freshness SHALL remain visible; incompatible or stale inputs SHALL retain ordinary reports and explicitly historical offline facts.

#### Scenario: Unsupported or stale statistics boundary
- **WHEN** a selected statistical release becomes stale or its retrieval fails
- **THEN** the last retained fact stays historical and ordinary local reports remain reachable

### Requirement: Reviewable too little chart data state
A financial chart SHALL show exact zero, one-point and partial data. Missing values SHALL break trend segments and changes; no selected empty range SHALL fabricate a trend or crash.

#### Scenario: Too little chart data boundary
- **WHEN** a capital series contains one valid snapshot or an unavailable interior observation
- **THEN** the exact available values remain readable and no line or change bridges the missing interval

### Requirement: Reviewable offline state
Offline writes SHALL retain local results and separate queued upload, device application and original unknown receipt. A repeated delivery SHALL create no second financial effect.

#### Scenario: Offline boundary
- **WHEN** an offline command later receives the same acknowledgement twice
- **THEN** the local balance remains exact and one operation is acknowledged once

### Requirement: Reviewable permission denied state
A denied or changed permission SHALL explain its affected action, retain recoverable work, and expose manual or local alternatives. Background and protected execution SHALL not bypass current access.

#### Scenario: Permission denied boundary
- **WHEN** capture or service permission is denied while a draft is open
- **THEN** no accepted write occurs and the draft or manual alternative remains reachable

### Requirement: Reviewable uncertain or duplicate capture state
Uncertain captures and duplicate candidates SHALL retain source identity, corrections and explicit match/separate decisions. Pending settlement or overlap SHALL not create an automatic accepted payment.

#### Scenario: Uncertain or duplicate capture boundary
- **WHEN** a late connected-source observation overlaps a reviewed transfer or workbook row
- **THEN** the original accepted movement remains unique and unresolved evidence stays reviewable

### Requirement: Reviewable save or apply failure state
Failure SHALL preserve unsaved input and publish exact saved, failed and unresolved outcomes. Unknown external or local results SHALL resolve their original command before retry.

#### Scenario: Save or apply failure boundary
- **WHEN** one reviewed operation fails or has an unknown outcome
- **THEN** the interface retains its input or original receipt without falsely reporting complete success

### Requirement: Reviewable shared access changed state
Each reviewed command SHALL recheck current book, role and revisions. Changed authority SHALL block mutation and preserve recoverable pending work within its original scope.

#### Scenario: Shared access changed boundary
- **WHEN** write access changes after review and before confirmation
- **THEN** no write commits under stale authority and the pending work remains recoverable

### Requirement: Reviewable hidden or locked state
Hidden or locked views SHALL mask sensitive financial text, accessible values, chart marks and disclosure previews. Reveal or unlock SHALL be deliberate and SHALL not grant write authority.

#### Scenario: Hidden or locked boundary
- **WHEN** a detail, map or sharing review is opened while hidden or locked
- **THEN** its protected projection contains no sensitive amount or private disclosure

### Requirement: Reviewable empty context state
An empty context or filtered source list SHALL explain its scope and offer a valid first action, link, manual alternative or filter reset.

#### Scenario: Empty context boundary
- **WHEN** connector filters match no supported capability
- **THEN** the list explains the absence and provides reachable recovery without claiming a connection

### Requirement: Reviewable cancelled task state
Cancellation SHALL return to the prior context without a success claim. Dirty drafts SHALL require explicit discard; pending remote work SHALL retain its original outcome identity.

#### Scenario: Cancelled task boundary
- **WHEN** a person cancels a changed connector, API or spreadsheet draft
- **THEN** a discard review preserves input until explicit discard and creates no grant or delivery

### Requirement: Privacy-projected system surface snapshot

The host app SHALL be the only writer of one dated system surface snapshot. With the app lock on, the snapshot SHALL hold no content. With hidden mode on, it SHALL hold no amount and no financial mark, and it SHALL keep dates, counts, and names. Extensions and intents SHALL only read it.

#### Scenario: Hidden mode before the snapshot leaves the app

- **WHEN** hidden mode is on and the app writes the snapshot
- **THEN** the snapshot contains no amount, no over status, no income marker, and no chart series
- **AND** the budget days left, the upcoming item count, and the trip dates remain

#### Scenario: App lock

- **WHEN** the app lock is on
- **THEN** the snapshot state is locked and every widget shows its name, the lock symbol, and Locked with no figure

### Requirement: Upcoming-due notification

Upcoming-due reminders SHALL be opt-in and separate from daily logging. Payment reminders SHALL contain the kind of event and when it occurs. They SHALL omit names and amounts, and the app SHALL remove previously delivered or pending financial notifications that carry details.

#### Scenario: Generic reminder

- **WHEN** Reminders are on and Rent is due tomorrow
- **THEN** The pending request has the title "Planned payment" and the body "Due tomorrow."

### Requirement: System surface links

A system surface SHALL open its destination through a `veyrandi://open` link that holds only stable identifiers. The host app SHALL reject a malformed link, SHALL ignore a link for another space, and SHALL keep the destination behind the app lock.

#### Scenario: Malformed link

- **WHEN** the app receives a link with an unknown path or an extra query item
- **THEN** the app does not navigate

### Requirement: Populated native financial roots
The native app SHALL present all five roots from accepted scoped data, with financial calculations from Core, source-record routes, complete values and missing-input recovery. Plans, capital and reports SHALL expose their planned owner commands rather than a display-only balance.

#### Scenario: Create and revisit
- **WHEN** the user saves an opening and an expense, then relaunches
- **THEN** Overview, Transactions, Capital and Analytics show the accepted effects and source detail, while Planning changes only through planned commands

#### Scenario: Incomplete or hidden
- **WHEN** a report lacks a rate or amounts are hidden
- **THEN** the UI retains original values or safe placeholders, names the missing basis and offers the permitted recovery without inventing a total

### Requirement: Native transaction investigation
The native app SHALL provide results, typed filters, search by text and locale-aware amount, retained result context, selection, detail, correction, classification, attachments, location, split and grouped Trash recovery. Read-only or revoked access SHALL not authorize mutation.

#### Scenario: Correct a filtered result
- **WHEN** the user edits a result opened from a filtered report
- **THEN** the accepted result updates once and Back returns to the same query, filters and source context

#### Scenario: Hidden amount search
- **WHEN** the user searches while amounts are hidden
- **THEN** amount matching is disabled and no accessible result reveals the hidden value

### Requirement: Native reviewed entry and capture
Native Add SHALL provide the chosen entry default, method chooser, manual forms, voice, receipt/image, file mapping, capture review, current space/account selection and drafts. Save SHALL follow durable acceptance; failed or cancelled work SHALL preserve recoverable input without a false success.

#### Scenario: First create and retry
- **WHEN** a reviewed entry save fails and the user retries
- **THEN** the draft remains editable, the prior balance stays accepted, and successful retry changes the ledger once

#### Scenario: Denied capture
- **WHEN** a capture permission is declined
- **THEN** the affected route explains the denial and manual or supported file entry remains usable

### Requirement: Personal facts at first sight
Personal facts SHALL show the values that the person has set: the money value of 1 hour, the time to financial independence, the range of the life-time estimate, and the numbers of saved facts and sources. A number that is not read SHALL NOT show as zero. The money value of 1 hour is the hourly rate itself, so it SHALL stay in money in each display unit, with the wording "$25.00 an hour". When the estimate is available and its count is on, the page SHALL start with a life line: the age today, the range from the 10th to the 90th percentile, the median, and a sunrise mark at the age of financial independence. The life line SHALL be a thread mark: solid to today and dashed after today, with a tick at each end of the range and a longer tick at the median. The center of the sunrise mark SHALL be at its age. The text below the line SHALL name the population and SHALL say that this is not a forecast. At an accessibility text size the rows SHALL have no symbol, and the life line and its text SHALL be below the rows of the estimate.

#### Scenario: Change the independence scenario
- **WHEN** the person saves a higher yearly saving and returns to Personal facts
- **THEN** the sunrise mark moves one time to the earlier age, and the row shows the new time

#### Scenario: Hidden amounts or no estimate
- **WHEN** amounts are hidden
- **THEN** the line has no sunrise mark, and a row with a set value shows the hidden mark and not the money value or the time to independence
- **AND** with no estimate, or with the count off, the line does not show

### Requirement: Connections at first sight
Connections SHALL start with a map of the channels: Apple Pay and the share sheet into the book, and the Personal data API and the spreadsheet folder out of it. An open channel SHALL have a solid line and a closed channel a dashed line. The book mark SHALL show the number of payments that wait for a review. The map SHALL be a thread mark, and its tint SHALL mark the waiting payments only. Each row SHALL keep its state in words. For the spreadsheet folder, the words SHALL say that a folder is chosen, because the delivery is manual. At an accessibility text size the page SHALL have no map and the rows no symbol.

#### Scenario: A payment arrives
- **WHEN** Connections is open and it receives a new Apple Pay payment
- **THEN** one light moves along the Apple Pay line into the book and the number increases
- **AND** with Reduce Motion, only the number changes

#### Scenario: Nothing is connected
- **WHEN** there are no payments, no active token and no folder
- **THEN** only the share sheet line is solid, and the rows show No payments yet, No tokens and Not set

### Requirement: Scoped native settings
Native Settings SHALL expose appearance, entry defaults, currencies/rates, language/region, notifications, data/backup, membership, sync, connections and AI settings with their correct person or space ownership. Positive actions SHALL use their actual services, distinguish local from remote outcomes and preserve authority boundaries.

#### Scenario: Persist preferences
- **WHEN** the user changes appearance, language and the default account and relaunches
- **THEN** the chosen settings remain within their declared scope, and hidden presentation follows its explicit lifetime policy

#### Scenario: Open entry defaults
- **WHEN** the user opens Entry mode in Settings
- **THEN** the page loads the stored entry defaults and shows their controls, or says that they could not be opened and offers Retry

#### Scenario: External authority
- **WHEN** the user reviews a connection or sync action
- **THEN** the UI identifies scope, capabilities and pending or unknown delivery; source read permission grants no execution authority

### Requirement: Native analysis conversation
Native Ask AI SHALL expose readiness, model/profile choice, context and recipient consent, conversation, evidence, follow-ups, usage/limits and durable history. Validated proposals SHALL require separate reviewed application through the common command boundary; a completed request SHALL appear in history.

#### Scenario: Complete then reopen
- **WHEN** a configured analysis route completes a request and the user relaunches
- **THEN** history opens the same conversation, evidence and usage while no proposed financial change has been applied automatically

#### Scenario: Cancel or unknown
- **WHEN** the request is cancelled or the delivery outcome is unknown
- **THEN** the app retains the scoped outcome, does not invent an answer or retry a charged request blindly, and provides the permitted recovery

### Requirement: Native authentication and private presentation
Native privacy SHALL provide optional system authentication with its declared fallback and retained destination, immediate background cover, and safe populated financial, accessible and external projections. Hidden values SHALL not change saved inputs or disclose signs and sensitive facts.

#### Scenario: Unlock intended route
- **WHEN** the app locks while a record detail or unsaved form is open
- **THEN** the cover reveals no private context and successful system authentication restores the intended route and draft

#### Scenario: Authentication cancelled
- **WHEN** the user cancels or fails system authentication
- **THEN** the app remains locked without destroying the intended context

### Requirement: Integrated native financial components
Native roots SHALL integrate the production Difference card and real analysis status presentation. Values and routes SHALL come from accepted calculations; analysis state SHALL follow actual service work and cancellation, not a decorative timer or debug gallery.

#### Scenario: Open source from summary
- **WHEN** the user opens the Difference summary or a category chip
- **THEN** the native app opens the scoped source records with the same accepted calculation basis

#### Scenario: Analysis interrupted
- **WHEN** an analysis operation is interrupted
- **THEN** the status component reaches the truthful terminal state and Reduce Motion retains the same required controls

### Requirement: Native protected system surfaces
Widgets, Siri, Shortcuts and Live Activity SHALL provide their planned native UI with minimal dated privacy-safe snapshots, explicit availability and protected execution. The host app SHALL own financial writes; a system action SHALL open a complete reviewed draft or use an explicitly authorized deterministic command.

#### Scenario: System entry
- **WHEN** the user invokes a configured entry shortcut
- **THEN** the host app opens a scoped review with the supplied values, and no payment is saved before the required confirmation

#### Scenario: Concealed Shortcuts catalog
- **WHEN** the host writes a catalog while amounts are hidden
- **THEN** names, notes and amounts are absent from storage and search results
- **AND** neutral labels distinguish entities of the same kind and retain their identifiers

#### Scenario: Locked snapshot
- **WHEN** a widget or Live Activity reads while protection requires hiding
- **THEN** it exposes no financial name, amount, sign or private accessible value and provides a safe host-app handoff

#### Scenario: Accepted interface language retains its native command context
- **WHEN** a person changes the interface language in the open native Settings form
- **THEN** the accepted language and region controls remain reachable for review after localization reflow, with their exact saved selections
- **AND** the current financial scope, route, hidden state and original input locale of any paused draft remain unchanged

#### Scenario: Native cash flow retains its accepted source
- **WHEN** a person opens a dated cash flow report in Overview or Analytics
- **THEN** Core calculates income, net spending and difference from one accepted ledger read, the explicit reporting currency and retained rate facts
- **AND** the report retains the period and original component sources for detail navigation, and missing conversion suppresses a complete total

#### Scenario: Correct an accepted native account opening
- **WHEN** a person edits the name, opening amount or opening date of a current account
- **THEN** one checked original command retains account and opening identities, rejects stale revisions and preserves the historical account type and currency
- **AND** relaunch shows the accepted correction, while unknown outcomes resolve the original command without duplicate money

#### Scenario: Select and review several native records as one removal
- **WHEN** a person selects current filtered records and reviews removal
- **THEN** the review retains each selected record and its linked financial parts from one accepted source
- **AND** one checked original command removes the selection into one Trash group, while a stale or unknown outcome retains its scoped review for recovery
- **AND** changing the query clears selection and a removed record cannot remain selected

#### Scenario: Retain an explicit native expense category through draft and correction
- **WHEN** a person selects a current compatible category, saves a raw expense draft, relaunches and corrects the accepted expense
- **THEN** the same scoped category and classification identity survive, the classification equals the exact corrected component amount and the real account has one corrected effect
- **AND** wrong scope, inactive or incompatible category rejects without silently replacing the choice with no category

#### Scenario: Review native record payee and context without changing money
- **WHEN** a person reviews a selected component payee, record note and report exclusion
- **THEN** one revision-checked original command accepts the explicit current-space payee choice and retains all financial component and movement identities, values, dates, classifications, place and funding references
- **AND** a stale source requires new review, a failed save retains input, and an unknown acknowledgement resolves the original command without duplicate money

### Requirement: Native reviewed commands survive interruption without automatic dispatch

Every native financial Save SHALL retain its exact reviewed command identity,
original scoped trusted read basis, original unit decoding context and review
instant in protected local storage before execution. A storage failure SHALL
prevent a new financial dispatch.

#### Scenario: Review storage fails or source authority changes
- **WHEN** review storage cannot confirm retention, or the current store, principal, scope, generation or access revision differs
- **THEN** a new financial dispatch is blocked, the recoverable intent remains available for permitted review, and no imported history or source read permission authorizes a write

### Requirement: Relaunch resolves reviewed commands without dispatch

Relaunch SHALL resolve accepted active-journal receipts without executing
another command, retain unresolved reviews, and require explicit current
authorized review before a new execution. Imported backup reviews SHALL remain
source-scoped provenance and SHALL NOT grant execution authority.

#### Scenario: Save acknowledgement is lost and the app terminates
- **WHEN** a checked native Save commits but its acknowledgement cannot be read and the process ends
- **THEN** relaunch retains the same original operation and resolves its accepted receipt without duplicate money or automatic dispatch

### Requirement: Reset an example that cannot open

When the demonstration space cannot open, the error SHALL name the example and
offer Reset example instead of Retry. Reset example SHALL delete only the
demonstration space, including records the person added to it, then seed and
open a fresh example. Personal stores and the personal choice MUST NOT change.

#### Scenario: Reset a damaged example
- **WHEN** the example store cannot open and the person chooses Reset example
- **THEN** a fresh example Overview opens with Example data and Start with my data available

#### Scenario: Personal data stays
- **WHEN** the person resets the example
- **THEN** personal stores, personal preferences, and the personal choice do not change

#### Scenario: Personal error keeps Retry
- **WHEN** the personal records cannot open
- **THEN** the error offers Retry and no reset, and it offers Restore local backup when the registry is readable

### Requirement: Category chip order in the entry form

The category chip field of an Expense or Income form SHALL show six active categories that the record type permits, then All. The six SHALL be the categories with the most records of the space, dated in the last 90 days; with an equal count, the category whose name comes first SHALL be chosen. The chips SHALL be in order of their names, so that a save moves no chip that stays in the six. The app SHALL compute the chips from the records and SHALL store no order.

#### Scenario: Most used, in order of the names

- **WHEN** in the last 90 days the space has 9 expense records in Groceries, 4 in Transport, and 1 in Health, and the person opens an Expense form
- **THEN** the first three chips are Groceries, Health, and Transport, in that order

#### Scenario: A save moves no chip

- **WHEN** Groceries has 3 records and Eating out has 2, and the person saves two more records in Eating out
- **THEN** the chips stay Eating out, then Groceries

#### Scenario: A seventh category

- **WHEN** seven categories have records in the period
- **THEN** the category with the fewest records is not a chip; with an equal count, the one whose name comes last is not a chip

#### Scenario: Record before the period

- **WHEN** Rent has 30 records that are all older than 90 days, Cafes has 2 records in the last 90 days, and six other categories have 1 record each in the period
- **THEN** Cafes is a chip and Rent is not

#### Scenario: Period boundary

- **WHEN** today is 2026-11-23 and a category has one record dated 2026-08-26 and one dated 2026-08-25
- **THEN** the count of that category is 1

#### Scenario: Equal counts

- **WHEN** Cafes and Books each have 2 records in the period
- **THEN** Books comes before Cafes

#### Scenario: Category of the other type

- **WHEN** Salary is an income category with 12 records in the period and the person opens an Expense form
- **THEN** Salary is not one of the chips

#### Scenario: Archived category

- **WHEN** the most used category is archived
- **THEN** it is not one of the chips, and the next categories move up

#### Scenario: No records in the period

- **WHEN** the space has no record in the last 90 days
- **THEN** the chips are the first six permitted categories in order of their names

#### Scenario: Removed record

- **WHEN** a record is removed and the form opens again
- **THEN** the count of its category does not include the removed record

### Requirement: Scoped system output

Widgets SHALL preserve their configured financial scope and distinguish render contexts.

#### Scenario: Scoped widget output remains correct

- **WHEN** A configured book or entity is unavailable
- **THEN** The widget says that its configured content is unavailable and does not show another scope

### Requirement: Platform session completion

Audio and location work SHALL follow the lifetime of their requests. Background sync SHALL report actual changes and refresh affected mounted data. A temporarily busy space SHALL retain its pending link.

#### Scenario: Platform session completion remains correct

- **WHEN** The person stops audio, dismisses location, or receives a system link during work
- **THEN** Work stops at the request boundary and valid pending navigation survives

### Requirement: Native Overview spoken money

Overview's accessible monetary text SHALL name the currency in full in the selected locale and retain the exact displayed value, pinned fractional precision and requested sign. An estimate SHALL retain its qualification. Hidden and unavailable values SHALL expose only their existing localized state text.

#### Scenario: English zero

- **WHEN** Overview shows an exact zero EUR amount in English
- **THEN** its spoken text names euros and retains the zero value and two fractional digits
- **AND** its visible text remains `€0.00`

#### Scenario: Russian signed and foreign-currency amounts

- **WHEN** Overview exposes a signed negative or positive amount in Russian with a currency independent from the locale
- **THEN** its spoken text retains the amount, sign and full localized currency name
- **AND** its visible text keeps the existing localized symbol format

#### Scenario: Estimate, unavailable and hidden amounts

- **WHEN** an Overview amount is estimated, unavailable or hidden
- **THEN** estimated money keeps the localized approximation qualification
- **AND** unavailable text does not become a zero amount
- **AND** hidden text contains neither an amount nor a currency value

#### Scenario: Currency-name punctuation survives sign normalization

- **WHEN** an English spoken BAM amount is positive or negative and requests an explicit sign
- **THEN** the spoken numeric sign is `+` or U+2212 respectively
- **AND** the complete localized currency name retains its original `Bosnia-Herzegovina` hyphen
- **AND** sign normalization does not replace punctuation inside currency names

### Requirement: Native Overview period scope

One month control SHALL drive Cash flow, Categories, the last week in that
period and the selected month's Net worth change. Independently scoped blocks
SHALL state their own dates. Overview SHALL begin in the current month and Over
time and remember later mode choices.

#### Scenario: Week at month boundary
- **WHEN** the selected month ends inside a week
- **THEN** Week and Top spending use that last week with the selected week-start policy and compare only the same covered days of the preceding week

### Requirement: Goal tile mark of the native Overview

The goal tile of the native Overview SHALL show the first goal with the compact goal mark: ten threads that a lens gathers to one target point, across the tile, with the caption and the percent in one row below the mark. The mark SHALL have no loop: it moves only with the entrance of the tile and with a change of the funded share.

#### Scenario: Goal mark keeps incomplete progress visibly open
- **GIVEN** a goal funded to EUR 996 of EUR 1000, displayed as 99 percent in the compact tile
- **WHEN** its goal mark has a way of 134 points from its start to its target point
- **THEN** the light on the threads stops 8 points or more before the target point, and the target point is an empty ring
- **AND** the light never shows more than the funded share, only an actually reached target fills the target point, and ordinary 60 percent progress retains its proportion
- **AND** an invalid or nonfinite share draws no light, while exact financial text and accessibility values remain unchanged

#### Scenario: Reached and over-funded goal in the tile
- **WHEN** the first goal is funded to its target or above it
- **THEN** the light is on the whole way, the target point is full, and the caption states that the goal is reached
- **AND** the percent states the exact compact value, also above 100 percent

#### Scenario: Hidden amounts in the tile
- **WHEN** Hide amounts is on
- **THEN** the mark shows no light and an empty target point for each funded share
- **AND** the tile shows no percent and no caption

#### Scenario: The mark is still at rest
- **WHEN** the Overview root is on screen and no data changes
- **THEN** the goal mark draws one time and no timeline drives it

#### Scenario: Reduce Motion in the tile
- **WHEN** the tile enters or the funded share changes with Reduce Motion on
- **THEN** the mark shows the final state at once

### Requirement: Financial form input retains its meaning
The native forms SHALL prevent silent currency reassignment and blind reconciliation, mask stored amounts in private mode, and distinguish incomplete input from a failed save. A changed draft SHALL require a decision before dismissal. The forms SHALL support localized and large text.

#### Scenario: Change a financial unit
- **WHEN** a person switches the currency of a payment, goal, debt, subscription or book transfer, or reverses a manual quote
- **THEN** the old number cannot be applied silently to the new currency or pair

#### Scenario: Protect balances and retained fields
- **WHEN** amounts are hidden
- **THEN** the person cannot post an unseen adjustment or reveal stored private input by focusing a field

#### Scenario: Review a draft
- **WHEN** the person cancels a changed payment, subscription, shopping list or plan editor
- **THEN** they can continue or discard changes and a clean editor closes without a discard question
- **AND** the initial plan currency is part of the clean draft
- **AND** after an edit, a swipe cannot discard the plan and Keep editing retains all fields

#### Scenario: Correct input
- **WHEN** required or numeric input is invalid
- **THEN** the form identifies the issue before submission and retains the draft

#### Scenario: Read the choices
- **WHEN** a person opens a debt, subscription, converter or AI route editor
- **THEN** they can read localized choices, use essential fields and reach additional options

### Requirement: Native financial previews and feedback
The forms SHALL distinguish entry methods, keep changes and correction actions readable, show previews from the current input and mark success only after a confirmed save. Private mode SHALL conceal sensitive previews. Reduced motion SHALL keep the same final meaning and actions.

#### Scenario: Choose a method
- **WHEN** a person opens Add
- **THEN** the labeled cards distinguish amount first from type and account and each method takes one tap

#### Scenario: Change a record
- **WHEN** an edit changes the amount or category or makes a category incompatible
- **THEN** the form exposes the change or correction at the field and keeps the draft until the person acts

#### Scenario: Review a schedule
- **WHEN** a person changes a valid renewal rule
- **THEN** the dates reflect the rule including the choice for missing days

#### Scenario: Compare the draft
- **WHEN** a person reviews a transfer, balance difference, plan or purchase
- **THEN** the preview reflects current valid inputs and cannot commit a record

#### Scenario: Inspect the result
- **WHEN** a person saves a transaction
- **THEN** the check appears only on confirmed success and does not delay the next action
- **AND** unresolved work remains visible

#### Scenario: Conceal the preview
- **WHEN** a person hides amounts or uses reduced motion
- **THEN** hiding removes sensitive details immediately and reduced motion gives a static result

### Requirement: Consistent financial form corrections
A form SHALL preserve fresh input, show outstanding payments and use the same financial rules for the preview and confirmation. A converted budget value SHALL carry the estimate mark. The editor SHALL let the person undo a fee independently when the currency permits it.

#### Scenario: Review scheduled commitments
- **WHEN** a trial overlaps charge dates or a future payment has partial coverage
- **THEN** the preview retains the scheduled charges and the unpaid remainder, and excludes closed payments

#### Scenario: Change the currency
- **WHEN** the person enters an amount with no currency selected and selects a previous currency
- **THEN** an older draft cannot silently replace that amount

#### Scenario: Check installments and budgets
- **WHEN** rounding produces a zero payment or a valid budget has a zero limit
- **THEN** the purchase form explains the invalid schedule before save and the budget still shows the valid result

#### Scenario: Correct a transfer
- **WHEN** the person changes the fee without changing currency
- **THEN** the person can restore the previous fee or its absence without changing other fields
- **AND** hidden mode conceals the comparison

### Requirement: Native manual numeric input completion
The native manual record form SHALL provide one enabled and hittable Done action while numeric input has focus. One normal activation SHALL dismiss the keyboard and retain exact raw input without saving. Keyboard presentation SHALL NOT block the form's input-completion action. Locale validation, hidden amounts and explicit draft decisions SHALL remain enforced.

#### Scenario: Incomplete amount and explicit discard
- **WHEN** a user types the incomplete amount `12.` in English and activates Done
- **THEN** the keyboard closes and the exact raw amount remains `12.`
- **AND** Save remains unavailable and Keep editing preserves the form
- **AND** only explicit Discard removes the unfinished draft without creating a record

#### Scenario: Localized and protected input
- **WHEN** a user edits a localized amount or rate and completes input
- **THEN** the existing locale rules determine validity and precision
- **AND** hidden mode conceals retained input again after focus leaves the field

#### Scenario: Valid entry
- **WHEN** a user completes valid numeric input then saves or pauses the entry
- **THEN** the existing save, draft and correction commands retain their exact values and single-write behavior

### Requirement: Native Overview editor input completion preserves private Save authority

The Trip and Work insight editors SHALL own their native field focus and compose
one focused-only Done in the same native confirmation action group as their
existing Save, without private field keyboard toolbar hosts. Done SHALL retain
the active field identifier plus .done and clear focus without changing raw
input, saving or granting access to hidden saved values.

#### Scenario: Complete the active private input

- **WHEN** a person edits one of the six current Trip or Work insight private fields and chooses its native Done
- **THEN** exactly the current field.done action clears focus and dismisses the keyboard without saving or changing raw input
- **AND** the original field identity, full labels and native target geometry remain intact

#### Scenario: Observe the complete native input group at ordinary and largest text

- **WHEN** each original Trip or Work insight journey enters its original raw field values at ordinary or largest English text
- **THEN** the fixture retains the original focused native window, full hierarchy and field/action geometry before the original single Done activation
- **AND** one native window and bar own unique complete Done, Save and Cancel actions, each enabled, hittable and at least44x44, without overlaps
- **AND** the complete active field is below that bar and above actual keyboard and input-assistant UI
- **AND** Done removes the keyboard and its field-specific action while the same editor and exact raw input remain, without Save
- **AND** both original complete financial, accepted-link, calculation and relaunch journeys remain required at each text size without a font cap or orientation claim

#### Scenario: Shared input journeys wait for the existing adaptive root

- **WHEN** an original ordinary or largest Trip or Work insight journey launches or relaunches its isolated example book
- **THEN** its initial readiness check uses the same10-second existence bound and the actual native.accounts scroll owner
- **AND** ordinary text requires the existing native.overview.mode segmented control
- **AND** largest text requires one Other container with that identifier, both exact child buttons native.overview.mode.overTime and native.overview.mode.flow, and no segmented control with that identifier
- **AND** these four readiness checks add no UI action, reveal, retry or timeout and preserve all original complete financial, privacy, target-pixel,44-point, Done and relaunch checks
- **AND** the separate largest-text chart-mode test retains its original reveal, selection, target geometry and relaunch checks

#### Scenario: Switching fields or hiding values revokes replacement visibility

- **WHEN** focus moves away from a private input, submit or Done clears it, or hidden mode changes
- **THEN** the same local retained-name projection is reset and focus alone cannot reveal a saved value
- **AND** only a deliberate replacement in the current hidden field is exposed, with inactive hidden changes rejected

#### Scenario: Hidden replacement can be canceled without changing accepted facts

- **WHEN** the ordinary complete journey reopens the same accepted editor through public Hide amounts and editor routes
- **THEN** each saved private field conceals its original value before focus and after focus alone
- **AND** fresh deliberate replacement is exact only in that active field, and the same single native Done conceals it without closing or saving the editor
- **AND** explicit Cancel and relaunch restore the canonical visible display state, with the public command labeled Hide amounts and no visibility-toggle activation
- **AND** reopening preserves all accepted original Trip or Work insight inputs
- **AND** native captures and strict action/field geometry remain required, without inferring largest hidden or protected-device behavior

#### Scenario: Complete Cancel ink stays inside its native action target

- **WHEN** an original ordinary or largest Trip or Work input observation verifies its current native Done/Save/Cancel group
- **THEN** the unchanged original window, bar, full hierarchy and scalar geometry are retained, plus the exact unique native Cancel target screenshot before recognition
- **AND** the existing unmodified NativeExactValuePixels helper must recognize the complete Cancel word once inside that target's original pixels, without hints, custom words, resized pixels or alternate crops
- **AND** absent or incomplete target text fails even when the AX label,44-point frame, enabled/hittable state and nonoverlap checks pass
- **AND** Cancel uses native intrinsic width with the existing minimum44-point height and rectangular content shape; actual observed action targets must still meet the original44-by44 floor
- **AND** no font, explicit width, Spacer, Save/Done action, handler, privacy permission, financial assertion, gesture or deadline changes

#### Scenario: Largest complete input journeys reach existing root commands

- **WHEN** a complete largest Trip or Work input journey opens its existing Overview command before or after relaunch
- **THEN** only that input-route discovery uses nativeHeaderViewport(.overview,in:) and binds the unique actual Overview ScrollView, navigation bar, native window and exact Button owner in one positive public AUT PID
- **AND** the complete route uses at most16 total movements, with native fast coordinate discovery and no end hold only when the absolute distance between the existing command midpoint and current clear-viewport midpoint exceeds that viewport height, and the original measured slow positioning bounds otherwise
- **AND** far discovery spans the current measured clear viewport from44 points inside its lower edge to44 points inside its upper edge for upward travel, and the reverse for downward travel; near discovery retains its original midpoint,0.35-height cap,44-point minimum and4-point positioning margin
- **AND** every gesture remains in the known8-point root gutter within actual root/window/clear bounds and left of its owner, with requested and actual directional progress, remaining travel, baseline-bound target translation and stable PID/ownership retained
- **AND** the native window frame, positive PID and exact route ownership remain fixed, while each observation validates the current native bar and recomputes the clear viewport with nativeHeaderViewport; a native title collapse does not require bar or viewport frame equality across observations
- **AND** no progress, ambiguous ownership, invalid current bar/viewport or changed fixed window geometry or discovery geometry beyond its approved local bound fails without another action, sleep, larger movement count or deadline
- **AND** Trip requires its complete original Trips and events header, while largest Work requires the complete existing Open the insight caption inside its unique original native.overview.insight.open Link, at least44x44, enabled/hittable and wholly inside the actual clear viewport/window in points and capture pixels
- **AND** original full-window/AX/owner geometry and caption target pixels are retained before one accurate en-US OCR request with no expected-word input, language correction, scaling, retry or alternate crop; existing multiline reading must contain exactly the complete Open the insight phrase with original observation bounds inside its crop
- **AND** unchanged ownership and geometry are rechecked before the single caption tap activates that same Link and the original detail/Edit/editor oracles continue
- **AND** ordinary whole-header/card predicates, the global reveal helper, unrelated callers, the separate adaptive-mode test and every original complete financial/private-input/target-pixel/44-point/Done/relaunch/lifecycle check remain unchanged
- **AND** native fast release supplies no guaranteed travel distance or acceptance credit; all four current-source complete journeys remain required and an unmet16-movement bound remains a failure

#### Scenario: Approved local discovery geometry uses a baseline-bound physical limit

- **WHEN** an approved complete largest Overview input journey measures root stability or predicts owner/caption translation before editor entry
- **THEN** a private Overview-only comparison requires positive finite scale, finite raw origin/size components, strictly positive raw width/height, non-null/non-infinite rectangles, finite unrounded physical edge coordinates and at most1 physical pixel difference per corresponding edge
- **AND** each record matches both the original baseline and the immediately preceding record; cumulative owner/caption prediction uses total displacement from the original caption, so permitted residuals cannot accumulate
- **AND** positive PID, unique native route/window ownership, exact owner identifier/label, current viewport validation, actual directional progress and16 total movements remain required
- **AND** shared ShellFrameContainment and its immediate-neighbor and physical-edge negative tests remain unchanged
- **AND** all final exact owner/command geometry,44-point floors, whole-caption/OCR, native point/pixel containment and later editor/financial/privacy/relaunch gates remain unchanged
- **AND** more than1 pixel, invalid scale/data, different ownership, excessive baseline drift or an actual final physical-edge violation fails; a positive review model is not native acceptance

#### Scenario: Choose discovery mode without spending an extra movement

- **WHEN** an existing largest input-route command is not fully placed and the unchanged above/below guard permits a movement
- **THEN** the far/near choice compares the absolute command-to-viewport midpoint distance with the current viewport height
- **AND** above/below direction and overflow remain unchanged; near distance stays min(height*0.35,max(44,remaining+4)), with the existing midpoint finger start
- **AND** far span,44-point inner edges,8-point gutter, velocities, holds and16-total bound remain unchanged
- **AND** invalid geometry fails before a gesture, and native fast movement guarantees no travel distance
- **AND** actual progress, original and previous geometry binding, complete final caption/OCR/physical containment and all financial/private-input/Done/Save/relaunch checks remain required
- **AND** actual Swift regressions cover the observed A22 transition, exact midpoint boundary, unchanged distance limits and invalid data; passing those regressions alone grants no native journey acceptance

#### Scenario: Replacement requests native caret editing commands

- **WHEN** a complete original Overview input journey replaces an existing visible value
- **THEN** after the existing focus tap and keyboard readiness, its shared helper uses one further ordinary tap to request caret editing commands instead of selecting a word
- **AND** the original Select All command remains mandatory within the same10-second bound and is activated once before typing
- **AND** exact raw input, parent Done, explicit Save, accepted financial facts, privacy and relaunch checks remain unchanged
- **AND** absent Select All after the permitted native menu traversal fails without another selection gesture, another page, retry, sleep or greater timeout; numeric and text fields require actual complete native qualification

#### Scenario: An observed native edit-menu page reaches Select All

- **WHEN** word selection opens the original native first page without Select All
- **THEN** the shared existing traversal requires the unique native owner and one complete enabled/hittable Next Page action above the same keyboard and assistant, then activates it once
- **AND** the resulting Select All Button must pass the existing exact ownership,44-point, containment and original timeout checks before one activation
- **AND** an existing inline Select All MenuItem keeps its original strict checks and requires no page action
- **AND** both routes retain the same positive AUT PID and caller-owned editor/field/original frame/raw binding, checked before and after paging
- **AND** Investment keeps its original Form binding; Overview uses its existing editor and field without a value or field-ID exception
- **AND** no second page, retry, alternate selection, keyboard deletion, timeout increase or assertion removal is permitted; all original raw, financial, privacy, Done/Save and relaunch checks remain required

#### Scenario: The existing padded Work caption is one accessibility element

- **WHEN** the existing Open the insight caption is exposed inside its original native Link
- **THEN** accessibility grouping is applied after its existing padding and Capsule background without adding an action, label, layout or style
- **AND** the original unique StaticText query must still resolve the complete caption in the same owner; its actual native type and frame require observation
- **AND** original target pixels, complete hint-free OCR phrase, unit-box observation containment,44-point/native physical bounds and16-movement discovery remain required
- **AND** missing identity or type, inadequate frame, changed ownership or out-of-box OCR fails without another query, alternate crop, scaling, tolerance or retry

#### Scenario: A clipped native selection action is revealed inside its own popup

- **WHEN** the permitted native page exposes one Select All Button whose complete row is outside its actual popup viewport
- **THEN** the fixture identifies one app window, one CollectionView, its unique direct native Other owner, the same enabled action, one keyboard and the current assistant boundary
- **AND** finite positive raw rectangles and finite derived edges define the actual popup/window intersection above the keyboard and assistant; a virtual collection frame does not replace that viewport
- **AND** at most one measured slow native pan stays inside that popup with44-point internal vertical margins and moves toward the observed action; an oversized, horizontally clipped, ambiguous or unsafe target fails without a gesture
- **AND** the same positive app PID, caller-owned editor, original field frame and raw value remain bound before and after the pan
- **AND** window, physical popup, clear viewport, keyboard, assistant, action identity and size remain unchanged; virtual collection vertical translation is permitted only with measured action progress toward the viewport center
- **AND** the complete resulting action must pass all original enabled, hittable,44-point, window/collection and keyboard-clear containment checks plus actual popup containment before one Select All activation
- **AND** original before/after pixels, AX and geometry are retained; there is no second pan, second page, selection fallback, keyboard dismissal, retry, sleep or timeout increase
- **AND** no Form gesture is added; all original raw, financial, privacy, Done/Save, rotation, warning, lifecycle and relaunch assertions remain required

#### Scenario: Linked-record figures stay exact and readable

- **WHEN** a Trip record picker or another shared transaction row displays accepted financial components at ordinary or accessibility text sizes
- **THEN** the native row gives each purpose and its complete exact figure enough width, stacking when required without splitting a figure across lines
- **AND** a figure that exceeds the complete row shrinks as one unit to fit its line, preserving all digits, currency and exact accessible value without rounding, abbreviating, truncating or sideways scrolling
- **AND** at accessibility sizes the Trip switch is below the full-width record; its original identifier, binding, complete label and selected state remain the sole accessible selection control
- **AND** hidden mode keeps both visible and spoken projections masked, without a second exposed record label
- **AND** the largest Trip regression requires the original complete-cell pixels to contain the literal expected amount in one recognized text observation; the semantic switch label alone does not pass this check
- **AND** the original four semantic audit types remain enforced without issue handling on the largest picker; original selection, accepted links, money, save and relaunch assertions remain required; extreme values, locale and privacy need native verification

#### Scenario: Filled Overview inputs retain visible purposes

- **WHEN** a Trip or Work input contains a draft or accepted value
- **THEN** its original purpose remains visible beside or above the TextField, including each currency code, and the field retains the matching accessible label
- **AND** the existing stable native field layout changes direction without replacing the field, binding, focus or retained privacy projection
- **AND** labels may wrap while the original keyboard, Done, Cancel, Save, identifiers, raw values and hidden behavior remain unchanged
- **AND** post-relaunch readback verifies visible complete purpose labels in the same editor as well as the unchanged accepted raw values; an empty-field placeholder or an accessible label alone is insufficient

#### Scenario: An accepted extreme record has a complete native read route

- **WHEN** a fresh zero-opening account accepts the literal income499999999999999999999999999999999999.99 EUR through the real entry commands
- **THEN** the same-store largest-text relaunch retains the full independently specified formatted value and exact account balance
- **AND** original one-line pixels expose the leading currency/digits and trailing minor units through bounded native horizontal gestures in the actual shared record summary
- **AND** native row selection and hidden-mode semantics retain the same record identity and do not reveal amount or direction while hidden
- **AND** original pixels, AX and failures are retained; no injected success, formatter-derived expected value, rounding, truncation, font cap or private accessibility API substitutes for the real command journey

### Requirement: Overview editor Done target keeps the existing Save authority

The complete Done Button SHALL keep a minimum44-point target with default native
toolbar styling. The existing Save and Cancel commands, initialization,
revision/conflict handling, financial calculations, links and explicit durable
Save authority SHALL remain unchanged.

#### Scenario: Explicit Trip Save retains exact accepted facts

- **WHEN** the original complete Trip journey saves edited budget350.25 and its accepted record link, then relaunches
- **THEN** the same edited name, exact budget and link survive under the original revision and Save contract
- **AND** Done cannot substitute for Save or acknowledge an unaccepted change

#### Scenario: Explicit Work insight Save preserves its calculation

- **WHEN** the original journey saves supplied cost900, net earnings3000 and paid hours120, then relaunches
- **THEN** the exact supplied inputs and result36 remain under the existing durable Save boundary
- **AND** original SDK runtime warnings and matching own-AUT Invalid-frame events remain qualification failures

### Requirement: Amounts and names in widgets

A widget SHALL show the amounts and names of its block on the Home Screen, on the Lock Screen, and in StandBy. On the Lock Screen and in StandBy it SHALL mark them privacy sensitive, so that the system covers them while the device is locked. Hidden mode and the app lock SHALL take priority over this rule. A widget SHALL provide no detailed-output preference.

#### Scenario: Home Screen budget

- **WHEN** hidden mode is off and the budget Groceries has EUR 120 left and 6 days left
- **THEN** the Home Screen widget shows the budget name, the amount left, and the days left

#### Scenario: Unlocked Lock Screen

- **WHEN** the device is unlocked and the rectangular budget accessory is shown for the same budget
- **THEN** the accessory shows the amount left and the days left

#### Scenario: Locked device

- **WHEN** the device is locked and the same accessory is shown
- **THEN** the system covers the amount and the name
- **AND** the days left can stay visible

#### Scenario: Hidden mode

- **WHEN** hidden mode is on and a widget is rendered for the Home Screen, the Lock Screen, or StandBy
- **THEN** the widget shows no amount, no sign, and no financial mark
- **AND** its accessibility label contains no amount

#### Scenario: App lock

- **WHEN** the app lock is on and a widget is rendered
- **THEN** the widget shows its name, the lock symbol, and Locked with no figure

### Requirement: Widget privacy state change

When hidden mode or the app lock comes on, the app SHALL remove the system surface snapshot and request a new render of each widget. The new state SHALL apply to a widget at its next render.

#### Scenario: Hidden mode comes on

- **WHEN** the person turns on hidden mode while a widget shows amounts
- **THEN** the app removes the snapshot and requests a reload of all widget timelines
- **AND** the next render of the widget shows no amount
- **AND** an earlier render can stay visible on an unlocked device until that render

#### Scenario: App lock comes on

- **WHEN** the person turns on the app lock while a widget shows amounts
- **THEN** the app removes the snapshot and requests a reload of all widget timelines
- **AND** the next render of the widget shows its name, the lock symbol, and Locked

### Requirement: Widget gallery sample

When the widget gallery shows a Veyrandi widget and no readable system surface snapshot exists, the widget SHALL show a sample with made-up names and amounts of the current month. The sample SHALL use the currency and the formats of the device language. Its amounts SHALL fit the currency: each amount, chart line and total SHALL be multiplied by one power of ten for the currency, such as 100 for rubles and yen and 1 for euros and dollars, so that a rent of 650 EUR shows as 65 000 RUB (owner decision 34, 2026-12-29). The factor SHALL be at most 100, so that each sample amount of a small widget fits its line in full. The sample SHALL use no exchange rate. When a readable snapshot exists, the gallery SHALL show the widget from that snapshot.

#### Scenario: Gallery with an empty store

- **WHEN** the app is installed and was never opened, and the person opens Add Widget > Veyrandi
- **THEN** each widget shows sample figures, for example the budget Monthly with its amount left and its days left
- **AND** no widget shows only grey bars or "No space yet"

#### Scenario: Gallery after the first open

- **WHEN** the app wrote a snapshot and the person opens the widget gallery
- **THEN** each widget shows its state from the snapshot, such as Locked or the real figures

### Requirement: Trip Live Activity by choice

The app SHALL start the trip Live Activity only when the person turns on Trip on Lock Screen in Settings. The setting SHALL be off in a new install. Turning it off SHALL end a running trip Live Activity.

#### Scenario: Setting off

- **WHEN** a trip is in progress and Trip on Lock Screen is off
- **THEN** the app starts no Live Activity

#### Scenario: Setting turned off

- **WHEN** the person turns off Trip on Lock Screen while the trip Live Activity runs
- **THEN** the app ends the Live Activity

### Requirement: Generic Live Activity content

The trip Live Activity SHALL show generic content in all render contexts. It MAY show days, counts, and dates. It SHALL omit names, amounts, and financial marks, and SHALL provide no detailed-output preference.

#### Scenario: Trip in progress

- **WHEN** a named trip with a budget is in progress
- **THEN** the Live Activity shows Trip and a day count, and its payload contains no trip name or amount
