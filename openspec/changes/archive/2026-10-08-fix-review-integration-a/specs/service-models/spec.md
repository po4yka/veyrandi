## ADDED Requirements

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
