---
paths:
  - Sources/VeyrandiCore/Domain/Ledger
  - Sources/VeyrandiCore/Domain/Records
  - Sources/VeyrandiApplication/Ledger/NativeRecordSplit.swift
  - Sources/VeyrandiApplication/Ledger/NativeRefundResplit.swift
---
# ledger-models Specification

## Purpose
Define shared ledger records and pure integrity checks without database or provider execution.

## Requirements

### Requirement: Account and accepted event integrity
The domain SHALL model accounts with independent currency units, editable day-start openings, optional classification, typed components and signed movements. Every movement of an event SHALL be nonzero, except the neutral movements of a retained deposit component. Validation SHALL reject wrong-scope or missing references, denomination mismatch, duplicate currency units and inconsistent split or transfer effects.

#### Scenario: Multiple currencies and meaningful movements
- **WHEN** one account has EUR and USD units and a zero opening
- **THEN** both units and the opening are valid
- **AND** an event with a zero movement on an expense, a duplicate unit or a mismatched movement denomination is rejected

### Requirement: Explicit balance and refund basis
Balance queries SHALL add effective non-trashed movements on or after the opening and at or before the financial cutoff. Imported agent history SHALL stay outside balances, statements, and daily closing amounts even if the opening moves. Missing pre-anchor basis SHALL remain unknown. Refund allocations SHALL preserve received cash, cap allocation at received amount and expose excess against the original purchase.

#### Scenario: Opening and future cutoff
- **WHEN** an opening 100 is dated October 1, expense 20 is September 30 and expense 25 is October 5
- **THEN** October 3 balance is 100 and October 5 balance is 75
- **AND** a query before October 1 has an unknown basis

### Requirement: Review and replay records
Evidence, drafts, classifications, import rows, matches, command outcomes, revisions, trash and bilateral transfers SHALL have distinct typed records. Pure checks SHALL distinguish same-payload replay from conflict, reviewed valid import selection from unresolved rows, and 30-day grouped recovery from expiration. These records MUST NOT claim durable storage or remote authority.

#### Scenario: Retry and trash expiry
- **WHEN** a stored operation identity is replayed with the same or a changed digest
- **THEN** it returns the prior outcome or an explicit conflict respectively
- **AND** trash expires exactly 30 elapsed days after removal

### Requirement: Atomic accounting execution
The Core SHALL execute a scoped batch against one validated ledger read. It SHALL bind operation identity to the typed payload, check expected revisions, replace corrected effects once, preserve one opening per unit and return the previous outcome for an identical replay. A failed batch MUST leave the original value unchanged. Trash and restoration SHALL apply to whole events, retain prior lifecycle state, and enforce the 30 elapsed day recovery limit. Reconstructed reads SHALL retain replay and revision state.

#### Scenario: Correction and replay
- **WHEN** opening 100 has expense 20 replaced by expense 15 and the replacement command is repeated
- **THEN** the balance is 85 and no second expense or revision is added
- **AND** a different payload with that operation identity conflicts

#### Scenario: Atomic failure and recovery
- **WHEN** one operation in a batch has a stale revision or a missing reference
- **THEN** no operation takes effect
- **AND** a trashed transfer can restore all sides and fees before its expiry but cannot restore at expiry

### Requirement: Accounting projections
The Core SHALL return financial-date balances with unknown or unavailable opening coverage and a separate nonnegative deficit. Period activity SHALL count components once, exclude transfer principal from consumption, subtract refunds on their selected dates and disclose missing alternate dates without fallback. Archived records SHALL retain financial effects; trashed records SHALL lose effects.

#### Scenario: Date and deficit rules
- **WHEN** a future actual lies outside the cutoff and an earlier actual has no bank date
- **THEN** the financial balance excludes only the future actual and the bank-date activity reports the missing date
- **AND** a signed balance of -20 has deficit 20

### Requirement: Balanced card principal settlement
Core SHALL accept balanced same-currency debt-principal movements between liquid cash and a credit account, with a positive component amount equal to each side. The ledger read MUST resolve a credit side and reject arbitrary balanced noncredit debt movements. Funding consumption MUST validate outgoing liquid cash and the incoming card side without creating an expense. Separate foreign-currency parts require captured accepted conversion evidence.

#### Scenario: Pay a card from cash
- **WHEN** a debt-principal component 40 moves cash -40 and card +40
- **THEN** both balances change once, the repayment reserve consumes 40, and consumption expense remains unchanged.

### Requirement: Scoped effective rule resolution
Rule resolution SHALL validate the space of all supplied matched rules before ranking and SHALL exclude removed rules from selection. A removed higher-priority rule SHALL not override an effective rule.

#### Scenario: Removed rule precedes effective rule
- **WHEN** a removed matched rule has a higher priority than an effective matched rule
- **THEN** the effective rule supplies the result.

#### Scenario: Foreign lower-priority rule
- **WHEN** matched rules from different spaces have different priorities
- **THEN** resolution fails with a scope error.

### Requirement: Consistent interest component direction
An accepted interest component SHALL have one economic direction. Mixed incoming and outgoing interest SHALL use separate components rather than a net magnitude that cannot be classified by activity and report calculations.

#### Scenario: Netted interest in one component
- **WHEN** a component of interest 1 has movements positive 2 and negative 1
- **THEN** event construction fails rather than accepting a record that activity calculation cannot read.

### Requirement: Stable historical account type
Account edits SHALL not change the account type when any unit has an opening or accepted historical movement, including recoverable removed activity. Changes to names or explicit inclusion policy remain permitted. An unused account can change type.

Account-unit edits SHALL preserve the owning account after an opening or historical movement. Validation SHALL consider both pre-command and working activity, so operation order or movement correction cannot remove this protection. An unused unit can change its owning account.

#### Scenario: Bank history becomes credit history
- **WHEN** an edit changes a bank account with an opening or prior movement into a credit account
- **THEN** the command fails atomically instead of reinterpreting its historical activity.

#### Scenario: Reparent a historical unit before changing account type
- **WHEN** a command moves an anchored unit to another account, with or without a later type change
- **THEN** the command fails atomically before ownership can reinterpret history.

#### Scenario: Correct activity before reparenting its original unit
- **WHEN** a command first redirects a historical movement to another unit and then changes the original unit's owning account
- **THEN** the command fails because pre-command history still protects the original unit.

#### Scenario: Reparent an unused unit
- **WHEN** a unit has neither pre-command nor working activity and is moved to another valid account
- **THEN** the command can commit the new ownership.

### Requirement: Manual per-operation conversion

The application SHALL accept a positive exact manual rate for any distinct supported fiat currency pair without network access. The rate SHALL mean destination units per source unit. It SHALL preserve manual provenance and the explicit financial date in the accepted operation. Conversion preview and ledger acceptance SHALL use the same exact calculation and destination minor-unit rounding. Zero rounded movements SHALL be rejected.

#### Scenario: Manual conversion without a provider

- **WHEN** a user enters a positive manual rate for distinct supported fiat currencies
- **THEN** the application returns the converted amount and its immutable manual basis without a provider call

#### Scenario: Invalid manual input

- **WHEN** the rate is zero, negative, malformed, or unrepresentable, the pair has the same currency code, or the amount has invalid precision or rounds to zero
- **THEN** the application rejects the input with an explicit validation error

#### Scenario: Exact preview acceptance

- **WHEN** an operation attaches a manual basis and movements from the conversion preview
- **THEN** the ledger accepts the same destination amount even when the exact product needs more decimal digits than an intermediate Decimal can hold

#### Scenario: Corrected manual rate

- **WHEN** a command replaces an operation with a new manual basis and converted movements
- **THEN** balances reflect the replacement once, replay is idempotent, and the original immutable basis remains unchanged

### Requirement: Account funding eligibility policy
An account inclusion policy SHALL carry only the liquid funding setting. The setting SHALL be rejected for credit and investment accounts, because credit and investment value never create eligible received funds. Cash, bank, savings and deposit accounts MAY carry the setting; its default is on for cash, bank and savings only. Consolidated asset total inclusion SHALL return with its own derivation; Core MUST NOT store a setting that no calculation reads.

#### Scenario: Credit account with a liquid override
- **WHEN** a credit or investment account is built with liquid funding on
- **THEN** construction fails with an invalid value error
- **AND** a deposit account with liquid funding on is valid

### Requirement: Single-pass unit balances
The ledger SHALL return the balance of every account unit at one cutoff with the same result as asking for each unit alone, including unavailable and unknown openings, trashed events and deficits. The work SHALL grow with units plus events, not with units times events.

#### Scenario: Several units at one cutoff
- **WHEN** a ledger has an anchored unit, a unit without an opening and a unit whose opening is dated after the cutoff
- **THEN** the balance list equals the three single-unit balances
- **AND** a trashed event changes none of them

### Requirement: Draft completeness by purpose and state
A draft SHALL be complete only when its purpose, account unit, dates and a positive amount at entry precision are present and the purpose names its own direction on one account: expense, fee and deposit exposure (outgoing), income, refund and deposit return (incoming), or retained deposit (neutral, no money moves). Transfer principal, asset principal, debt principal, interest and reconciliation SHALL fail completeness because one account unit and a positive amount cannot state their sides or sign. A draft in the ready-for-review or accepted state SHALL be complete. A draft in the invalid state SHALL name at least one issue.

#### Scenario: Purpose that needs two sides
- **WHEN** a complete-looking draft has the transfer principal purpose
- **THEN** the completeness check fails with an invalid value error
- **AND** the same draft with the expense purpose passes

#### Scenario: Incoherent draft state
- **WHEN** a draft with an empty candidate is built as ready for review or accepted, or as invalid with no issue
- **THEN** construction fails with an invalid value error

### Requirement: Valid import mapping
An import mapping SHALL name a supported date format, a decimal separator, and columns for typed fields that include date and amount. Column names SHALL be non-blank after trimming and unique across fields. The supported date formats SHALL be year-month-day with hyphens, day.month.year, day/month/year, month/day/year and year/month/day with slashes, year.month.day, either year-first form with a time, day/month/year with slashes and a time, and 年月日.

#### Scenario: Mapping without an amount column
- **WHEN** a mapping lists only a date column, a blank column name, two fields on one column, or the date format "yyyy-MM-dd HH:mm"
- **THEN** construction fails with an invalid value error

#### Scenario: Valid mapping
- **WHEN** a mapping lists date and amount on different columns with the format "dd.MM.yyyy"
- **THEN** construction succeeds

### Requirement: Import selection of active rows
Selecting import rows for commit SHALL accept only ready rows whose record is active and whose draft is complete. A trashed or archived row SHALL fail with an invalid state error. An unknown row identity SHALL fail with a missing reference error.

#### Scenario: Trashed ready row
- **WHEN** a ready import row is trashed and its identity is selected
- **THEN** selection fails with an invalid state error
- **AND** the active ready rows of the same batch remain selectable

### Requirement: Cross-batch import idempotency
Core SHALL identify an imported row by the source content digest and the stable source row identity. Given the prior accepted rows, a pure check SHALL return the earlier command result for every row of a batch with the same digest and row identity. Selection that is given the prior accepted rows SHALL fail for a row that was already accepted. The same amount and date SHALL NOT identify a row. A mapping revision is the revision of the import batch record.

#### Scenario: Repeat of an accepted row
- **WHEN** a batch is read again with the same content digest and a row identity that an earlier batch accepted
- **THEN** the check returns the earlier command result for that row
- **AND** selecting that row for commit fails with an invalid state error

#### Scenario: Same identity in other content
- **WHEN** a row has an accepted row identity but its batch has a different content digest
- **THEN** the check returns no prior result for it

### Requirement: Finite review instants and non-blank match basis
Match decisions, counterparty aliases, evidence observations and attachment expiry SHALL reject a non-finite instant when they are built. A match decision SHALL reject a blank basis. The evidence matching run MAY keep its own checks as a second line.

#### Scenario: Bad persisted decision
- **WHEN** a match decision is built with a blank basis or a non-finite review time
- **THEN** construction fails with an invalid value error
- **AND** a counterparty alias with a non-finite review time fails the same way

### Requirement: Category applicability on classification
A ledger SHALL reject a classification split whose category does not permit the purpose of its component. An expense category permits expense, fee and refund components and interest that leaves an account. An income category permits income components and interest that enters an account. A category that allows both permits all of these. No category SHALL classify transfer principal, asset principal, debt principal, deposit exposure, deposit return, retained deposit or reconciliation components. The same split without a category stays valid.

#### Scenario: Expense category on income
- **WHEN** a split classifies an income component with an expense-only category
- **THEN** reading the ledger fails with an invalid value error
- **AND** an income or both category on the same component is accepted

#### Scenario: Category on a transfer principal
- **WHEN** a split classifies a transfer principal component with any category
- **THEN** reading the ledger fails with an invalid value error

### Requirement: Category hierarchy lifecycle
An effective category SHALL NOT have a parent without financial effect. Cycles, missing parents and wrong-scope parents stay rejected.

#### Scenario: Active child of a trashed parent
- **WHEN** a catalog holds an active child category under a trashed parent
- **THEN** hierarchy validation fails with an invalid state error
- **AND** a trashed child under a trashed parent is valid

### Requirement: Report exclusion
A ledger event SHALL carry an explicit report-exclusion setting that is off by default. Report calculation SHALL produce no rows and no gaps for an excluded event, even when the report selection would include it. Exclusion SHALL NOT change balances, deficits or reconciliation.

#### Scenario: Excluded expense
- **WHEN** an expense event of 20 is marked excluded from reports and a report covers its period
- **THEN** the report has no row for it
- **AND** the account balance still includes the 20

### Requirement: Active rule resolution with compatible merge
Classification rule resolution SHALL consider only active rules: archived and trashed rules SHALL NOT apply. A text condition SHALL be non-blank after trimming. A rule with no conditions is a default rule that matches every candidate. When several active rules share the best rank, resolution SHALL merge compatible actions into one result and SHALL fail with a conflict when two actions name different categories. Merged tags are the union of all tags, the merged category is the one named category or none, and the merged exclusion is on when any action sets it. The result SHALL NOT depend on input order.

#### Scenario: Archived rule
- **WHEN** an archived rule has a better rank than an active matched rule
- **THEN** the active rule supplies the result

#### Scenario: Compatible equal-rank actions
- **WHEN** two active rules of the same rank name one category and different tags, or one names a category and the other only a tag
- **THEN** the result has the category and both tags
- **AND** two different categories at the same rank fail with a conflict

#### Scenario: Blank text condition
- **WHEN** a rule is built with a text condition of only spaces
- **THEN** construction fails with an invalid value error

### Requirement: Explicit classification rule rank
A classification rule SHALL state its order as a rank where the lowest rank wins. The field name and the documentation SHALL make the direction visible and SHALL NOT use the word priority for it.

#### Scenario: Lowest rank wins
- **WHEN** two active matched rules have rank 1 and rank 2
- **THEN** the rank 1 action is the result

### Requirement: Bilateral side amounts at entry precision
Each side of a cross-space transfer SHALL be a nonzero amount at the entry precision of its currency. A source amount with more fraction digits than its currency allows SHALL fail even when the converted amount rounds to the destination.

#### Scenario: Sub-minor-unit sides
- **WHEN** a same-currency transfer has sides of -100.005 and 100.005 EUR, or a cross-currency source of -100.004 EUR
- **THEN** construction fails with a precision error

### Requirement: Exact conversion in bilateral transfers and refund coverage
A cross-space transfer and a refund coverage basis SHALL validate the converted amount with the same exact calculation and destination minor-unit rounding as ledger acceptance and conversion preview. A supplied conversion basis SHALL be rejected when both currencies are equal.

#### Scenario: Long-digit rate at a rounding tie
- **WHEN** 1234.56 EUR converts at the rate 0.50000405002592016588906168999481596683 to USD
- **THEN** the destination 617.29 is accepted and 617.28 is rejected, in a cross-space transfer and in a refund coverage allocation

#### Scenario: Unused basis
- **WHEN** a transfer or a refund coverage with equal currencies carries a conversion basis
- **THEN** construction fails with an invalid value error

#### Scenario: Accepted foreign transfer
- **WHEN** -100 EUR and 90 USD carry a EUR to USD basis of 0.9
- **THEN** the transfer is valid and retains the basis
- **AND** a wrong destination amount, a reversed pair or a missing basis fails with the specific error

### Requirement: Consistent bilateral transfer state
A pending cross-space transfer SHALL NOT have both sides acknowledged, because that result is complete. A complete transfer SHALL have both sides acknowledged. A conflict SHALL carry a reason that is non-blank after trimming. Authority checks SHALL report a missing space revision as a missing reference and a different revision as a conflict.

#### Scenario: State against acknowledgements
- **WHEN** a transfer is pending with both sides acknowledged, or in conflict with a blank reason
- **THEN** construction fails
- **AND** a pending transfer with one acknowledgement and a conflict with a reason are valid

#### Scenario: Missing authority
- **WHEN** the authority check receives no revision for one of the two spaces
- **THEN** it fails with a missing reference error
- **AND** a different revision for a space fails with a conflict

### Requirement: Bilateral side event reconciliation
Core SHALL provide a pure check that a cross-space transfer matches its two side events: the event identities and spaces equal the transfer references, each event is a bilateral side with the correlation equal to the transfer identity, the source is outgoing and the destination is incoming, and the principal movement of each event equals the side amount. Both events SHALL have financial effect.

#### Scenario: Matching side events
- **WHEN** both events carry the transfer correlation, the right directions and movements equal to the side amounts
- **THEN** the check passes

#### Scenario: Mismatch
- **WHEN** an event has another correlation, the wrong direction, another identity or space, or a different principal amount
- **THEN** the check fails with an invalid value or missing reference error

#### Scenario: Removed side event
- **WHEN** one of the two side events is trashed
- **THEN** the check fails with an invalid state error

### Requirement: Evidence record validation
External evidence identity strings SHALL be non-blank after trimming and stored trimmed; a blank revision SHALL be stored as no revision. An evidence observation SHALL have a non-blank provenance, a finite observation time and an amount at entry precision. Manual evidence SHALL NOT carry an external identity.

#### Scenario: Weak evidence
- **WHEN** an observation has whitespace provenance, a sub-minor-unit amount or a non-finite time, or manual evidence carries an external identity
- **THEN** construction fails with an invalid value or precision error
- **AND** an identity with revision "  " equals the same identity with no revision

### Requirement: Unique typed links
A set of tag links SHALL NOT repeat a target and tag pair, and SHALL NOT link a tag to both an event and one of its components or splits, or to both a component and one of its splits. Evidence links SHALL NOT repeat an evidence, target and relation triple. Attachment links SHALL NOT repeat an attachment and target pair. Report association validation SHALL apply the tag rule.

#### Scenario: Inherited and repeated tags
- **WHEN** a tag is linked to an event and to a component of that event, or the same tag link appears twice
- **THEN** validation fails
- **AND** the same tag on two different components is valid

### Requirement: Attachment descriptor validation
An attachment descriptor SHALL have a blob reference that is an opaque identifier of 1 to 128 ASCII letters, digits, hyphens and underscores, a media type of the form type/subtype in lowercase without parameters, a positive byte count, a checksum of 64 lowercase hexadecimal digits (SHA-256), and a finite expiry time when retention expires. A path-like reference SHALL fail.

#### Scenario: Unsafe descriptor
- **WHEN** a descriptor has the reference "../secret", a media type "pdf", a checksum of whitespace or a non-finite expiry
- **THEN** construction fails with an invalid value error

### Requirement: Consistent reconciliation record
A reconciliation SHALL always use the financial date. Its basis SHALL NOT take a date basis input until another basis is supported. An adjustment reference SHALL be accepted only when the statement and ledger values differ.

#### Scenario: Zero difference with an adjustment
- **WHEN** a reconciliation with equal statement and ledger values names an adjustment event
- **THEN** construction fails with an invalid value error

#### Scenario: Other date basis
- **WHEN** a book reconciles a statement at a cutoff
- **THEN** the ledger value is the balance by financial date at that cutoff
- **AND** the reconciliation basis offers no way to name another date basis

### Requirement: Refund allocation integrity
A refund allocation SHALL NOT cover the refund component itself. A set of effective refund links SHALL NOT hold two links for the same refund and purchase pair. Links without financial effect are ignored by this check.

#### Scenario: Self-coverage and duplicate pair
- **WHEN** an allocation names the refund as its purchase, or two effective links cover one purchase from one refund
- **THEN** construction or validation fails with an invalid value error
- **AND** a trashed duplicate does not fail

### Requirement: Purchase-level refund excess
Refund excess SHALL be computed per purchase from all effective links that cover it, in the purchase currency, and SHALL equal the covered total less the purchase cost when positive and zero otherwise. Unlinked refunds cover no purchase. The actual refund cash is never clamped.

#### Scenario: Two partial refunds
- **WHEN** two links of 60 EUR cover a purchase of 100 EUR
- **THEN** the excess is 20 EUR
- **AND** a trashed link does not count

### Requirement: Replay identity comparison
A command identity SHALL carry a payload digest that has at least one non-whitespace character. Two identities with the same operation ID, digest and set of expected revisions SHALL be equal and SHALL replay, whatever the order of the expected revisions. A ledger replay SHALL bind the full command, including the typed payload, the author device and the reason. A retry with the same operation ID and any other difference MUST conflict.

#### Scenario: Blank digest
- **WHEN** a caller builds a command identity with a digest of only spaces or new lines
- **THEN** construction fails as an invalid value named "payload digest"

#### Scenario: Reordered expected revisions
- **WHEN** a stored command is retried with the same expected revisions in a different order
- **THEN** the retry returns the prior outcome and adds no second effect
- **AND** the standalone replay check returns the same outcome

#### Scenario: Same digest label with another payload or device
- **WHEN** a retry reuses the operation ID and digest but changes an operation, the author device or the reason
- **THEN** the ledger reports a conflict and leaves the book unchanged

### Requirement: Representable ledger totals
A ledger read MUST reject a state whose totals cannot be represented exactly. For each account unit, the sum of the absolute values of its effective opening and effective movements MUST be representable. For each currency, the sum of the amounts of all effective event components MUST be representable. A command that would create such a state MUST fail atomically with the numeric error and leave the original book unchanged. Trashed records do not count until they are restored.

#### Scenario: Movements that overflow the decimal limit
- **WHEN** two effective expenses on one unit have amounts whose sum needs more than 38 significant digits
- **THEN** the command that adds the second expense fails with a precision loss
- **AND** the book still reports the balance of the first expense

#### Scenario: Restore into an unrepresentable state
- **WHEN** a restore would make an unrepresentable total effective again
- **THEN** the restore fails atomically and the group stays in trash

#### Scenario: Ordinary amounts
- **WHEN** totals stay inside the decimal limit
- **THEN** balances and activity totals are returned without an error

### Requirement: Reconstructed ledger consistency
Command records and trash entries SHALL be constructible by an adapter through public initializers that validate them. A command record MUST have a result whose identity equals the command identity and whose ID equals the command operation ID. A trash entry MUST have prior events with distinct IDs and financial effect, and its group members MUST equal the references owned by those events. A reconstructed ledger read MUST also meet these rules. Each trashed event MUST appear in exactly one trash group. Each journal result MUST be committed, and its targets MUST include every explicit target of its command and stay in the book space. Each revision record MUST name an existing entity, MUST NOT exceed that entity revision, MUST be unique for its target and revision, and MUST match a committed target of its command. Each committed target MUST have one revision record for its command. A violation fails the read as an invalid state, a missing reference or a duplicate identity.

#### Scenario: Rebuild retained state from independent records
- **WHEN** an adapter builds a command record and a trash entry from stored values and reconstructs the book
- **THEN** the book keeps replay, trash and revision state and an identical replay returns the prior outcome

#### Scenario: Orphan trashed event
- **WHEN** a book holds an event in trashed state that no trash group covers, or covers twice
- **THEN** reading the book fails

#### Scenario: Inconsistent result or revision
- **WHEN** a journal result has another ID than its operation, is not committed, or lacks a target of its command
- **THEN** reading the book fails
- **AND** a revision record above the entity revision, or without a matching committed target, also fails

#### Scenario: Violated trash, unit and catalog invariants
- **WHEN** a reconstructed book has a removed unit, opening or movement unit, a removed counterparty or category on an effective event, a trash entry with wrong prior or current effects, a missing removal or revision command, a rewound generation or a balanced debt movement without a credit side
- **THEN** reading the book fails with the specific error for that invariant

### Requirement: Unique exchange basis identity
An exchange basis ID SHALL denote one basis across the whole ledger. The same ID MAY repeat in several events only with an identical basis value. Two different bases with one ID MUST fail the read as a duplicate identity.

#### Scenario: One ID with two rates
- **WHEN** two events embed the same basis ID with different rates
- **THEN** the ledger read fails as a duplicate identity

#### Scenario: Shared identical basis
- **WHEN** two events embed one identical basis
- **THEN** the ledger read succeeds

### Requirement: Foreign-currency debt principal
A debt-principal component whose movements use another currency than the component SHALL be read in the movement currency. The ledger read SHALL total each movement currency in its own currency and SHALL apply the credit-side rule to each zero-sum currency group. A read MUST NOT fail with a currency mismatch for a component that event validation accepted.

#### Scenario: Card payment in a foreign currency
- **WHEN** a debt-principal component of 100 EUR has movements of -110 USD on cash and +110 USD on a credit account, with an accepted EUR to USD basis of 1.10
- **THEN** the event and the book are accepted
- **AND** a zero-sum USD pair between two non-credit units is rejected as a balanced debt credit side

### Requirement: Command guard rails
A command SHALL have at least one operation. Its targets MUST be distinct. The set of expected revisions MUST equal the set of targets that already exist, and each expected revision MUST equal the current revision. A removal MUST name at least one event, and every named event MUST exist and have financial effect. A restore MUST name an existing trash group. A correction MUST NOT change a removed event. A command MUST NOT write a removed record directly. The command instant MUST NOT precede the last update of a record it changes. A failed command MUST leave the original book unchanged.

#### Scenario: Each guard rejects
- **WHEN** a command is empty, repeats a target, omits or adds an expected revision, removes an empty or missing or already removed event, restores a missing group, corrects a removed event, writes a removed record directly, or uses an earlier instant
- **THEN** the command fails with the error for that rule
- **AND** the original book value is equal to its value before the command

### Requirement: Detailed history changes
When a command asks for detailed history, the ledger SHALL record a before and after snapshot for every changed account, unit, opening, event, category and counterparty. The ledger MUST NOT record a detailed change whose before and after snapshots are equal. Trash and restore change lifecycle state only and SHALL record revisions without a detailed change.

#### Scenario: Unit, category and counterparty edits
- **WHEN** a command with detailed history renames a category and edits a unit and a counterparty
- **THEN** each revision record holds a before and after snapshot

#### Scenario: Trash without a no-op change
- **WHEN** a command with detailed history trashes an event
- **THEN** the revision record has no detailed change

### Requirement: Bilateral side events
A ledger event with bilateral side topology SHALL be created only. An edit, trash or restore of such an event MUST fail in the single-book command path until a paired command exists. Among events with financial effect, a correlation and direction pair MUST appear at most once.

#### Scenario: Trash one side alone
- **WHEN** a command trashes an event that is one side of a bilateral transfer
- **THEN** the command fails and the book is unchanged

#### Scenario: Edit one side alone
- **WHEN** a command replaces a bilateral side event, or turns a local event into a side event
- **THEN** the command fails

#### Scenario: Duplicate correlation and direction
- **WHEN** a book holds two effective events with the same correlation and direction
- **THEN** reading the book fails as a duplicate identity

### Requirement: Single trash removal per command
A command SHALL contain at most one event removal operation. A command with more than one MUST fail with an invalid value named "multiple event removals" before it changes anything. One removal operation MAY name many events.

#### Scenario: Two removal operations
- **WHEN** a command holds two removal operations with disjoint events
- **THEN** the command fails with the named invalid value
- **AND** one removal operation naming both events succeeds and creates one trash group

### Requirement: Stable edit order
An edit SHALL replace a record at its existing position. A new record SHALL be appended. Trash and restore SHALL keep event positions. Lists of accounts, units, openings, events and catalog entries, and balances returned by unit, MUST NOT depend on edit history.

#### Scenario: Edit the first unit
- **WHEN** a command edits the first of two units
- **THEN** the book lists the units in the same order and balances follow that order

#### Scenario: Same final state by two paths
- **WHEN** two books reach the same records by creating them once or by creating and editing them
- **THEN** their lists of records are equal in order

### Requirement: Stable historical unit currency and opening unit
An account-unit edit SHALL NOT change the currency of a unit that has an opening or a historical or working movement. An edit of an existing opening SHALL NOT move it to another unit. The command MUST fail atomically with an invalid state, not with a currency mismatch from the final read. History is measured on the pre-command records and the working records, as for account type.

#### Scenario: Currency change on a unit with history
- **WHEN** a command changes a unit from EUR to USD and rewrites its opening and events in USD
- **THEN** the command fails as an invalid state named "historical unit currency"

#### Scenario: Unused unit currency
- **WHEN** a unit has no opening and no movement in any state
- **THEN** a command can change its currency

#### Scenario: Move an opening
- **WHEN** a command moves an existing opening to another unit
- **THEN** the command fails as an invalid state named "historical opening unit"

### Requirement: Command clock errors
The ledger SHALL fail closed when a command instant is earlier than the last update of a record it changes, and when a restore instant is earlier than the removal instant. These failures MUST be distinct from expiry. A restore at or after the purge deadline MUST fail as expired.

#### Scenario: Lagging clock
- **WHEN** a command changes a record at an instant before its last update
- **THEN** the command fails as an invalid value named "command timestamp precedes record update"

#### Scenario: Restore before removal
- **WHEN** a group is restored at an instant before its removal instant
- **THEN** the restore fails as an invalid value named "restore before removal"
- **AND** a restore at the purge deadline fails as expired

### Requirement: Conversion rate date
An exchange basis embedded in an event SHALL have a rate date on or before the event financial date. A basis with a later date MUST be rejected when the event is built, because report and plan calculations select rates as of the financial date.

#### Scenario: Future-dated rate
- **WHEN** an event dated October 3 carries a basis dated October 4
- **THEN** event construction fails as an invalid value named "conversion rate date"
- **AND** a basis dated October 3 or earlier is accepted

### Requirement: Principal movement netting
For transfer principal and debt principal, the movements of one component on the same unit SHALL be netted before the received amount is compared with the component. The settlement sides SHALL be the units with a nonzero net. A component whose netted effect differs from its amount MUST be rejected.

#### Scenario: Offsetting movements on one side
- **WHEN** a transfer principal of 100 EUR has movements A -100, A +50 and B +50
- **THEN** event construction fails as an invalid value named "transfer amount"

#### Scenario: Plain two-sided transfer
- **WHEN** a transfer principal of 100 EUR has movements A -100 and B +100
- **THEN** the event is accepted

### Requirement: Cross-currency transfer shape
A transfer principal that has movements in more than one currency SHALL have exactly two currency groups after netting per unit. One group SHALL be outgoing, with every unit net negative. The other SHALL be incoming, with every unit net positive. Each group total SHALL equal the component amount converted to that currency. A zero-sum group, a mixed-sign group or a third currency MUST be rejected as an invalid value named "cross-currency transfer sides".

#### Scenario: Money created from a netted side
- **WHEN** a transfer principal of 100 EUR has movements EUR A -100, EUR B +100 and USD C +110 with a 1.10 basis
- **THEN** event construction fails as an invalid value named "cross-currency transfer sides"

#### Scenario: Valid conversion
- **WHEN** a transfer principal of 100 EUR has movements EUR A -100 and USD C +110 with a 1.10 basis
- **THEN** the event is accepted

### Requirement: Deterministic movement validation
Event validation SHALL check currency groups in ascending currency code order, so the same invalid event reports the same error in every process.

#### Scenario: Two invalid currency groups
- **WHEN** an event has an invalid EUR group and an invalid USD group
- **THEN** every run reports the error of the EUR group

### Requirement: Deposit component directions
A deposit exposure component SHALL have only outgoing movements. A deposit return component SHALL have only incoming movements. A retained deposit component reclassifies money that the deposit exposure already took from an account, so it SHALL be cash-neutral: it SHALL have at least one movement, and every movement SHALL have a zero amount on the account unit that held the deposit. A retained deposit with a nonzero movement, in either direction, MUST be rejected, so the retention cannot reduce a balance a second time. A retained deposit needs no accepted conversion basis, because it moves no money. The component amount of a retained deposit is the retained expense.

#### Scenario: Exposure, return and retention
- **WHEN** a 500 exposure leaves cash, a 300 return enters cash, and a 200 retention is recorded with a zero movement on the same unit
- **THEN** each event is accepted and the cash balance changes by -500 and then +300 only
- **AND** the retention leaves the balance of every unit unchanged

#### Scenario: Second cash outflow
- **WHEN** a retained deposit has a movement of -200 or +200
- **THEN** the event is rejected as an invalid retained deposit cash movement

#### Scenario: Zero movement on another purpose
- **WHEN** an expense, a fee, a deposit exposure or a deposit return has a zero movement
- **THEN** the event is rejected as an invalid zero money movement

### Requirement: Missing date disclosure
Period activity SHALL disclose every effective event that lacks the selected alternate date, whatever the requested period. Such an event MAY belong to the period, so the activity MUST report that it is incomplete. The financial date basis never reports a missing date.

#### Scenario: Event without a bank booking date
- **WHEN** a ledger has an event without a booking date and activity is requested for a period that contains its financial date or does not
- **THEN** the event appears in the missing list and the activity is incomplete in both cases

### Requirement: Activity manifest dates
The activity input manifest SHALL list every event of the book with its revision and financial date. For a non-financial date basis it SHALL also record the date of that basis, or an explicit missing marker. A trashed event stays listed so that a restore makes the activity stale.

#### Scenario: Bank value basis
- **WHEN** activity is requested on the bank value basis
- **THEN** each manifest entry holds the bank value date, or a missing marker named for that basis

### Requirement: Activity classification
Period activity SHALL classify each effective component by purpose. Expense, fee and retained deposit add to expenses. Refund adds to refunds. Income adds to income. Interest with incoming movements adds to income and interest with outgoing movements adds to expenses. Transfer, debt, asset, deposit exposure, deposit return and reconciliation purposes add to no total. Net spending is expenses minus refunds. Totals are kept per currency. The period includes both boundary days, and a trashed event adds nothing. Each date basis selects the matching event date.

#### Scenario: Purpose table
- **WHEN** one event for each purpose lies inside the period
- **THEN** each total holds exactly the amounts of its purposes and the included events list each event once

#### Scenario: Boundaries and bases
- **WHEN** events lie on the first day, the last day, the day before and the day after the period, for each date basis
- **THEN** only events whose selected date is on the first or last day or between them are included

### Requirement: Reconciliation freshness
A reconciliation SHALL carry the ledger generation it was read at as an explicit field of its basis. Its record revision SHALL keep the normal entity meaning. An adjustment MUST conflict when the generation differs from the book generation, and a reconciliation read always uses the financial date basis.

#### Scenario: Stale reconciliation
- **WHEN** a command advances the book after a reconciliation is read
- **THEN** the adjustment proposal fails with a conflict

#### Scenario: Fresh reconciliation
- **WHEN** the generation is unchanged
- **THEN** the adjustment event moves the unit by the difference

### Requirement: Accepted event annotations
The annotations of an event accepted from a reviewed draft SHALL carry the draft review note and the place of the draft associations. Report exclusion SHALL be on when the draft review sets it or when the matched classification rule action sets it. An explicit exclusion from either source wins, and no source can turn exclusion off for the other.

#### Scenario: Draft review excludes
- **WHEN** a draft review sets report exclusion and the matched rule does not
- **THEN** the accepted annotations are excluded from reports

#### Scenario: Rule excludes
- **WHEN** a draft review does not set report exclusion and the matched rule action does
- **THEN** the accepted annotations are excluded from reports

#### Scenario: Neither excludes
- **WHEN** neither the draft review nor the matched rule sets report exclusion
- **THEN** the accepted annotations are not excluded and carry the note

#### Scenario: Reviewed place
- **WHEN** a draft review names a place in its associations
- **THEN** the accepted annotations carry that place, and a review without a place gives no place

### Requirement: Native Account correction retains explicit input and Save authority

Account correction SHALL expose one native Done action only while an editor field is focused without an explicit keyboard toolbar host. Done SHALL clear focus without saving, changing raw input or granting hidden-value access. Inline Save, Cancel and all existing financial and recovery semantics SHALL remain unchanged.

The opening field SHALL retain its localized accessible name Opening balance independently of its placeholder and value, including while hidden, focused, typed, after Done and after a known Save failure. The accessible name SHALL NOT include the retained or typed financial value.

#### Scenario: Masking preserves the opening field purpose

- **WHEN** the same opening field is visible or hidden during the complete ordinary, largest-text or known-failure Account correction journey
- **THEN** its public accessibility label is exactly Opening balance in English at each existing input observation
- **AND** the hidden value remains the mask before typing and after Done or failure, while fresh input remains exact raw400 during typing
- **AND** original native pixels and full hierarchy precede the first hidden label assertion, and focused geometry facts retain the actual label
- **AND** no additional activation, timeout, financial command or weaker value assertion substitutes for the semantic name

#### Scenario: Complete native Done preserves the raw opening

- **WHEN** the user replaces the real Account opening500 with raw450.25 and invokes Done
- **THEN** the keyboard dismisses and the exact raw450.25 remains in the same editor
- **AND** Done disappears after focus ends without saving or mutating account facts
- **AND** Done remains complete and usable with a minimum44x44 native target while focused, separate from Cancel and actual keyboard UI at ordinary and largest text
- **AND** no delay, retap, focus rewrite or warning filter substitutes for qualification

#### Scenario: Explicit Save retains the corrected opening after relaunch

- **WHEN** the user invokes the unchanged inline Save and observes Account saved before relaunch
- **THEN** the same account retains its corrected450.25 opening
- **AND** the original command, raw parsing, name/type/currency/date and persistence assertions remain required
- **AND** original SDK runtime warnings and matching own-AUT Invalid-frame events must be absent for qualification

#### Scenario: Hidden and failed correction retains existing authority

- **WHEN** values are hidden, focus ends, or a correction is failed, retained or unknown
- **THEN** the existing masking and newlyTyped policy remain unchanged
- **AND** Done cannot save, discard, repeat a command or grant access to protected input
- **AND** original Save eligibility, Cancel restrictions and explicit review/retry behavior remain unchanged

#### Scenario: Largest correction preserves its responder through both poses

- **WHEN** the original raw450.25 opening is focused at largest English text and the native window rotates between portrait and landscape
- **THEN** the same field and keyboard remain active without a retap, delay or focus assignment
- **AND** the complete input is clear below the native Edit account bar and above actual keyboard or input-assistant UI
- **AND** unique complete Done and Cancel remain separate, enabled and hittable, with the original window pixels and hierarchy captured before assertions
- **AND** one Done then the unchanged explicit Save, Account saved acknowledgement and relaunch preserve the complete original financial journey
- **AND** any false observation fails before early return, without skipping a pose or claiming largest qualification

#### Scenario: Retain the original native edit-menu diagnostic boundary

- **WHEN** either original Account journey completes its single one-second opening-field press
- **THEN** the fixture retains the original native-window pixels and full app hierarchy before the existing Select All wait
- **AND** the exact Select All action, ten-second wait, raw450.25 replacement and complete Save/relaunch assertions remain unchanged
- **AND** diagnostic capture cannot count as successful selection, input geometry or native qualification

#### Scenario: Hidden Done and a known failed Save keep the original opening

- **WHEN** the original opening is500, amounts are hidden and the user enters fresh400 in the same Account correction field
- **THEN** the original opening remains masked before and after focus until fresh input is typed
- **AND** the mask is presentation only and never part of editable text; fresh400 is exactly400 in the visible and accessible field value
- **AND** masking preserves the raw draft, and invalid raw input remains subject to the unchanged strict parser
- **AND** one Done dismisses the keyboard, hides Done and masks the field again without Account saved
- **AND** one explicit Save through the existing read-only test executor reports the known save failure while the input remains masked and no saved acknowledgement appears
- **AND** explicit Cancel and Discard followed by relaunch show the same account with its original500 and no unfinished intent
- **AND** this regression adds no unknown-outcome or device-lock claim and leaves all financial commands and recovery authority unchanged

### Requirement: Retained Account correction names follow hidden display privacy
Account correction SHALL conceal the original saved name while amounts are hidden, including during focus alone. Display privacy SHALL preserve the raw name and exact account identity. Existing deliberate name editing, opening input and explicit Save, Cancel and failure authority SHALL remain unchanged.

Hidden opening presentation SHALL preserve the localized accessible name Opening balance without adding any financial value to that name. The mask and exact fresh typed value SHALL remain separate from the accessible purpose.

#### Scenario: Opening and focusing the hidden retained name
- **WHEN** Account correction opens with Hide amounts active and the saved name is Salary500more
- **THEN** the name field's visible and accessible value does not disclose that original saved name
- **AND** focusing the field alone does not disclose or change the saved name
- **AND** original native pixels and the full accessibility tree are captured before the privacy assertion

#### Scenario: Existing hidden correction can fail and be discarded
- **WHEN** the same account has an original opening500 and the person enters fresh400 while hidden
- **THEN** the existing single Done masks the opening without saving
- **AND** the existing explicit Save reports its known failure without a saved acknowledgement
- **AND** Cancel and Discard followed by relaunch preserve the same account, original Salary500more name and original500 opening without an unfinished intent
- **AND** no unknown-outcome or protected-device result is inferred from this known-failure scenario

### Requirement: Hidden retained-name updates preserve raw input until replacement
The shared retained-name projection SHALL reject an initial empty hidden-field update while no active replacement exists. Focus and blur SHALL preserve the retained raw name. The projection SHALL keep the original name concealed and SHALL NOT prepare or dispatch a financial command.

#### Scenario: Initial empty hidden display update
- **WHEN** a hidden retained-name field has no active replacement and sends an empty update during focus or blur
- **THEN** the projection rejects the update and the caller keeps its exact original raw name
- **AND** the same rule applies after display permission resets without erasing the current raw draft

#### Scenario: Deliberate replacement and deletion
- **WHEN** the person enters a replacement in the focused hidden field and then deletes that replacement
- **THEN** the projection accepts the exact replacement and its deliberate deletion to empty
- **AND** focus loss conceals the value without changing the raw draft
- **AND** visible edits continue to accept exact replacement and empty input without granting later hidden disclosure

### Requirement: Hidden account routes retain distinct scoped identity
Hidden native account rows and destination context SHALL show the saved account name with each digit as "•" (owner decision 2026-12-17) and the ISO currency, resolved by exact scoped account-unit identity. They SHALL preserve exact route, accepted money, visible original names and current amount presentation.

#### Scenario: Two same-currency accepted accounts remain distinguishable
- **WHEN** EUR500 and EUR100 accounts named Cash and Card 2 are hidden and the person opens Card 2
- **THEN** its row and detail context show "Card •" without a digit or amount
- **AND** showing details restores its original name and100EUR while Account1 remains500EUR

#### Scenario: Retained records and invalid references do not change identity
- **WHEN** another unit is inactive or a display reference is missing or foreign
- **THEN** each row keeps its own account and invalid references cannot select another account
- **AND** currency is not duplicated by the hidden row caption

#### Scenario: A long account name keeps its currency in the account menu
- **WHEN** a person opens the account menu of a record and the name with its currency has more than 56 characters
- **THEN** the menu shortens the middle of the name and shows its start, its end and the currency
- **AND** the selected account row shows the full name and the currency

### Requirement: Correction editors preserve their exact retained intent
Account correction and record payee/note editors SHALL resolve their original retained reviewed command through the authoritative executor before Discard, Keep editing or Review current source clears it. They SHALL retain raw fields and exact command/basis when cancellation or receipt lookup is blocked. A new review after confirmed abandonment SHALL use a fresh operation identity; an accepted original receipt SHALL reconcile as Saved instead of being discarded.

#### Scenario: Discard after a failed durable correction save
- **GIVEN** an account or payee/note correction has been retained and its ledger save fails
- **WHEN** the person confirms Discard or returns to editing
- **THEN** the exact operation/digest/basis is cancelled durably before local state clears, and relaunch does not offer the discarded command for execution
- **AND** the original accepted cash and record remain unchanged; edited replacement fields use a fresh operation identity

#### Scenario: Cancellation is blocked or the original was accepted
- **WHEN** an authoritative cancellation read/write fails, or the original correction has an accepted receipt
- **THEN** failure keeps the exact reviewed command and fields available without dismissing or preparing another command
- **AND** an accepted receipt produces Saved once, while a blocked outcome cannot be claimed as Discarded

#### Scenario: Retention failure keeps review without dispatch
- **WHEN** the reviewed command cannot be retained or its acknowledgement is uncertain before confirmation
- **THEN** the editor keeps its exact candidate, offers retry of retaining that review and does not dispatch it until durable retention is confirmed
- **AND** Retry review names the action only after a retention fails, and it stays through the retry; during the first retention the action keeps its Save label and accepts no input
- **AND** in the account correction, Retry original save names the action only after its save fails
- **AND** original receipt recovery and authoritative abandonment remain the only routes that resolve a retained intent

### Requirement: Entry defaults hide saved account names
The native Settings boundary SHALL preserve accepted identities and local input while providing this recovery and privacy behavior.

#### Scenario: Hidden saved name does not disclose financial text
- **WHEN** amounts are hidden and the saved default account name contains an amount or direction
- **THEN** the picker shows and speaks the account name with each digit as "•" and the original currency
- **AND** the stored reference and unsaved entry-default fields do not change

#### Scenario: Account selection requires deliberate reveal
- **WHEN** the person selects Show account details
- **THEN** the existing shell state reveals amounts across the app
- **AND** named account choices become enabled without changing the stored default

### Requirement: Entry creation waits for readable retained drafts
Native entry SHALL block manual creation, amount-first opening, full-form opening, and Repeat recent after its retained draft family read fails. A successful write of a new draft SHALL NOT clear that read failure. Only a successful retained-family retry SHALL enable those new-entry paths. Existing exact retained inputs and accepted financial state SHALL stay unchanged.

#### Scenario: Failed family read cannot be bypassed by an entry mode
- **WHEN** the retained draft family is unreadable but new-ID writes remain available
- **THEN** each new-entry mode leaves the form closed and creates no draft
- **AND** the recovery error stays visible until a successful read retry

#### Scenario: Recent accepted operation cannot bypass failed draft recovery
- **WHEN** the family read fails and the user selects Repeat recent
- **THEN** no replacement draft is created and the accepted original operation stays unchanged
- **AND** after a successful retry the same operation can populate an unprepared review draft

#### Scenario: Defaults read failure keeps manual entry available
- **WHEN** entry defaults are unreadable but the retained draft family is readable
- **THEN** manual entry remains available without an inferred account selection

### Requirement: Draft recovery leads unavailable entry choices
When scoped retained drafts cannot be read, the native Add chooser SHALL present the existing error and Retry before Manual, retained draft rows and Repeat recent. The full warning and Retry SHALL be visible inside the compact chooser viewport immediately without scrolling. Existing scope context SHALL remain visible.

#### Scenario: Unreadable draft family opens compact Add
- **WHEN** a readable accepted recent record exists but the retained draft family read fails
- **THEN** the complete warning and Retry appear inside the visible chooser viewport before disabled entry choices
- **AND** Retry is hittable without scrolling and no new draft or accepted operation is created

### Requirement: Confirmed prepared draft discard is reachable
After a nonaccepted save failure the native Discard draft action SHALL remain available when the entry session is idle. It SHALL call the existing authoritative exact-command abandonment before removing raw input or dismissing. An unresolved outcome SHALL keep the same operation, digest, captured basis, and input recoverable.

#### Scenario: Known nonaccepted prepared review is explicitly discarded
- **WHEN** a real save failure leaves an exact prepared draft and the user confirms Discard draft
- **THEN** the action can be activated and abandons that exact unaccepted review
- **AND** only after acknowledged removal does the form close
- **AND** relaunch contains no pending review, raw draft, or accepted expense

#### Scenario: Unknown outcome blocks destructive dismissal
- **WHEN** authoritative lookup is unavailable during confirmed discard
- **THEN** the form stays open with the original prepared identity and raw fields
- **AND** no replacement operation or second financial dispatch occurs

### Requirement: Accepted space presentation protects saved names
The shell SHALL validate accepted space presentation against the exact selected registry space, store and principal. Hidden presentation SHALL show saved restored-space names and monograms with each digit as "•" (owner decision 2026-12-17). Stored original names and financial authority SHALL remain unchanged.

#### Scenario: Hidden restored book keeps exact ordinal through reopening
- **WHEN** a real accepted registry contains two restored books with identical financial names and the second is selected
- **THEN** hidden chrome, Add and form scope labels show its name with no digit
- **AND** reopening or showing details preserves the exact selected identity and original name

#### Scenario: Invalid presentation identity is rejected
- **WHEN** the selected descriptor is missing, foreign, duplicated or differs from the financial store or principal
- **THEN** presentation construction rejects the input rather than guessing a name

#### Scenario: Personal and locale refresh preserve context
- **WHEN** the built-in Personal space is hidden or the interface locale changes
- **THEN** its localized built-in label stays available and the shell keeps navigation, privacy and accepted identity

### Requirement: Event place reference

The annotations of a ledger event SHALL carry an optional place reference. Without a place, the reference SHALL be absent. A ledger event SHALL reject a place reference from another space with `DomainValidationError.scopeMismatch`. One event SHALL name at most one place, and the place applies to all components of the event.

#### Scenario: Event at a place

- **WHEN** an expense event in a space names a place of the same space
- **THEN** the event is created and its annotations return that place reference

#### Scenario: Event without a place

- **WHEN** an event is created with default annotations
- **THEN** its place reference is absent

#### Scenario: Place of another space

- **WHEN** an event names a place reference whose space differs from the space of the event
- **THEN** event creation fails with `scopeMismatch` and no event is created

### Requirement: Native account-unit labels mask names without losing scoped identity
The native UI SHALL project visible and spoken account-unit labels from the exact scoped unit in the complete accepted book. Hidden labels SHALL show the saved account name with each digit as "•" and the original ISO currency. Visible labels SHALL preserve the original saved account name. A missing, foreign or duplicate context SHALL be rejected rather than matched by name or currency.

#### Scenario: Same-currency accounts remain distinct when hidden
- **WHEN** two EUR account commands are accepted after a USD unit in the same book
- **THEN** their hidden labels show each saved name with no digit in both supported languages
- **AND** filtering selectable units to EUR does not change either label
- **AND** original amounts, names and selected typed references remain unchanged

#### Scenario: Invalid display reference does not disclose another account
- **WHEN** a unit reference is missing, belongs to a different space or has duplicate context
- **THEN** the UI exposes Unavailable without a guessed account name
- **AND** no financial command is executed by display projection

#### Scenario: Hidden entry and funding review retain the chosen account
- **WHEN** the person enters an Expense or Transfer, or reviews an existing cash reservation in hidden mode
- **THEN** the same masked account name and currency remain visible and accessible in choices and reviewed source captions
- **AND** revealing amounts restores the original user-entered names without changing selection

### Requirement: Native record search states are explained accessibly
Native transaction rows SHALL expose selection accessibility values only in selection mode. Hidden search SHALL explain that amounts are not matched, while preserving existing current-space matching and correction behavior.

#### Scenario: Reading a normal record row
- **WHEN** selection mode is inactive
- **THEN** the record row has no Selected or Not selected accessibility value

#### Scenario: Searching while amounts are hidden
- **WHEN** native search is presented in hidden mode
- **THEN** a localized caption explains that amount matching is disabled
- **AND** non-amount search and accepted record corrections keep their existing behavior

### Requirement: Native assisted entry methods

The native Add chooser SHALL offer Text card, Voice, Receipt or photo, and File import. Each method SHALL state the data path before analysis, read speech, images, and files on the device, and end in the draft review. No method SHALL save a record before Save selected.

#### Scenario: Text card to the review

- **WHEN** the person types "Coffee 4.50, lunch 12.00" and taps Analyze on the device route
- **THEN** the draft review shows two checked cards and nothing is saved

#### Scenario: Voice transcript

- **WHEN** the person stops a recording
- **THEN** a Transcript header with Record again, the editable transcript, and "Analyze · N heard" appear

### Requirement: Exact capture values

Capture amounts and dates SHALL come from the exact parser, never from a model or `Double`. An ambiguous number SHALL give no amount. A model proposal SHALL change only a name in the text, the income kind, or a listed category.

#### Scenario: Localized amounts

- **WHEN** the text is "кофе 4,50, обед 12 вчера"
- **THEN** the amounts are 4.50 and 12 and the second date is yesterday

#### Scenario: Proposal outside the text

- **WHEN** a model names a shop that is not in the text
- **THEN** the card keeps the parser name

### Requirement: Draft review decisions and save

A card with no amount, several amounts, another currency, no date, or an invoice SHALL start unchecked and say why. Save selected SHALL commit the checked ready cards in order through the entry path. At the first card that fails, it SHALL stop, keep that card's draft and the cards after it in the review, and try them again on the next Save selected.

#### Scenario: Another currency

- **WHEN** the card reads "taxi $12" and the account is in EUR
- **THEN** the card is unchecked and cannot be saved from the review

#### Scenario: Save selected

- **WHEN** two cards are checked and the person taps Save selected
- **THEN** two expenses are saved and the Saved state says "Saved 2 records"

#### Scenario: Failed save

- **WHEN** the first of two checked cards cannot be saved
- **THEN** nothing is saved, both cards stay in the review, the first card keeps its draft, and the next Save selected saves both

### Requirement: Review summary sentence

The review SHALL open with one sentence. It SHALL count items neutrally unless all cards are selected, ready and unplanned with an account. For ready cards it SHALL name up to three items or the first two of a longer list, with selected amounts. It SHALL hide amounts in hidden mode and show one shared category chip only for a fully selected, visible batch except income. It SHALL report unresolved passages in a second sentence, "N not understood."

#### Scenario: Two expenses in one category

- **WHEN** coffee 4.50 and lunch 12.00 share Eating out
- **THEN** the sentence reads "Two expenses: coffee €4.50 and lunch €12.00, both Eating out."

#### Scenario: Many items in Russian

- **WHEN** five expenses are live and the language is Russian
- **THEN** the sentence reads "5 расходов: coffee, taxi и ещё 3."

#### Scenario: Review unresolved or planned items

- **WHEN** the amount needs a decision, no card is selected, no account is selected or a card is planned
- **THEN** the summary counts the items and unresolved passages without naming a completed transaction

### Requirement: Review of the data to send

On a cloud route that asks for a review, Analyze SHALL first show the recipient, what is sent, what stays on the device, the share of data kinds, and the exact text. Nothing SHALL be sent before Send. Cancel and Analyze on this iPhone SHALL send nothing.

#### Scenario: Data review before Send

- **WHEN** the person analyzes the Text card on the test recipient route
- **THEN** the sheet reads "Your text, 24 characters, goes to Test recipient. Everything else stays on this iPhone."
- **AND** the review of drafts appears only after Send

### Requirement: Own provider keys for AI

Settings SHALL offer OpenAI, Anthropic, and OpenRouter routes that use the person's own key. A key SHALL be stored in the Keychain of the device only after a free check passes, SHALL never be shown again in full, and a rejected replacement SHALL keep the previous key. OpenRouter SHALL also accept sign-in with OAuth PKCE and a state check.

#### Scenario: Rejected replacement

- **WHEN** a stored OpenAI key is replaced with a key that OpenAI rejects
- **THEN** the previous key stays and the page says that the key was not accepted

#### Scenario: Forged sign-in callback

- **WHEN** the callback state differs from the started sign-in
- **THEN** no code is exchanged and no key is stored

### Requirement: Model choice per provider

The model list SHALL come from the provider and keep only models with structured output. The person SHALL choose one model per provider, and a provider SHALL be usable only with a key and a model.

#### Scenario: Default model

- **WHEN** an Anthropic key is accepted and the list contains claude-haiku-5-5
- **THEN** claude-haiku-5-5 is chosen and can be changed to another listed model

### Requirement: Cloud route without silent switching

Ask AI and AI-assisted entry SHALL use the chosen provider and model, with the person's own account as payer and every recipient named. A request reviewed for one route SHALL NOT run on another route, and a provider failure SHALL NOT switch routes.

#### Scenario: OpenRouter recipients

- **WHEN** the model is anthropic/claude-haiku-5-5 on OpenRouter
- **THEN** the recipients are openrouter and upstream:anthropic, and routing denies data collection with no fallback

#### Scenario: Route changed after review

- **WHEN** the route changes after Ask AI prepared a request
- **THEN** the request fails with route changed and is not sent

### Requirement: Provider failures stay visible

Truncated, refused, or error answers, and answers that the provider reports as outside the requested schema, SHALL NOT become a complete result. A rate limit with a short hint SHALL retry once; key, credit, and spend failures SHALL NOT retry.

#### Scenario: Credit used up

- **WHEN** OpenAI answers 429 with insufficient_quota
- **THEN** the request fails once with credit used up and Veyrandi does not switch routes

### Requirement: Record attachments

The record page SHALL add, show, and remove photos and PDF documents of up to 10 MB on this device. Adding or removing an attachment SHALL NOT change the record. Hidden mode SHALL hide attachments. A changed attachment body SHALL be reported as damaged.

#### Scenario: Remove an attachment

- **WHEN** the person removes the photo of a record
- **THEN** the photo is gone and the record and its amount do not change

#### Scenario: Keep the receipt image

- **WHEN** "Keep the image with the record" is on and the receipt card is saved
- **THEN** the saved record has the image as an attachment

### Requirement: AI cost and usage

Before a cloud request, the review SHALL show a dated estimate when the model list or the price table has prices, labeled as an estimate. This applies to the data review of AI-assisted entry and to the Ask AI review. The data review SHALL count the input tokens with the provider only when the person asks, because the count sends the same data. After a request, the app SHALL show the usage and charge that the provider reported; without a reported charge, it SHALL show the charge of the reported tokens at the dated prices, labeled as calculated. Ask AI SHALL keep the usage with the result. The app SHALL add each completed answer to the total of its provider and month on this device.

#### Scenario: Estimate from the price list

- **WHEN** prices are 0.000001 and 0.000005 US dollars per token, the text has 300 bytes, and the output limit is 1,000 tokens
- **THEN** the estimate is at most 0.0063 US dollars, with 1,000 tokens for the instructions and the schema

#### Scenario: Estimate after a count

- **WHEN** OpenAI counts 321 input tokens for gpt-6.1-terra and the output limit is 8,192 tokens
- **THEN** the estimate is at most 0.0413 US dollars

#### Scenario: Calculated charge

- **WHEN** OpenAI reports 321 input and 40 output tokens for gpt-6.1-terra and no charge
- **THEN** the result shows a calculated charge of about 0.000521 US dollars with the date of the prices

#### Scenario: Count only on request

- **WHEN** the data review opens for OpenAI
- **THEN** nothing is sent until the person chooses Count the tokens or Send

#### Scenario: Refused answer

- **WHEN** the provider refuses or truncates an answer
- **THEN** the answer is not added to the monthly total, because the provider reported no usage for it

### Requirement: Trip link of AI-assisted entry

Save selected SHALL link each saved record to the trip that Add was opened from. A failed link SHALL keep the record in Drafts and say so.

#### Scenario: Link fails

- **WHEN** a card is saved from a trip and the link cannot be saved
- **THEN** the record is saved, its draft stays in Drafts, and the review says that the link is not saved yet

### Requirement: Spending explanation in Ask AI

Ask AI SHALL offer a spending question for selected accounts, for this month, the last 7 or 30 days, or from a chosen day through the cutoff. The finance core SHALL calculate net spending per category for that period and for the comparison period. Accounts in several currencies SHALL convert at the rates kept with the reviewed request. The app SHALL write the explanation from these exact values, with the records of each category and a full category list that does not use the model.

#### Scenario: Explanation from exact values

- **WHEN** Groceries were 40.00 EUR on 1 to 24 August and 70.00 EUR on 1 to 24 September, and Taxi were 30.00 EUR and 10.00 EUR
- **THEN** the total is 80.00 EUR, up 10.00 EUR, Groceries is a driver up 30.00 EUR, and Taxi is an offset down 20.00 EUR

#### Scenario: Day-based period

- **WHEN** the period is the last 7 days through 24 September
- **THEN** the current period is 18 to 24 September and the comparison period is 11 to 17 September

#### Scenario: Converted accounts

- **WHEN** the selected accounts have EUR and USD units, the reporting currency is EUR, and a USD to EUR rate is saved
- **THEN** USD spending is converted at that rate and the request keeps the rate

#### Scenario: Records of a category

- **WHEN** the person opens a category of the result
- **THEN** its records are listed and each one opens its record page

### Requirement: Model boundary of the spending explanation

The model SHALL receive only fact identifiers, change kinds, and change ranks, for at most the 20 largest changes, and SHALL only select drivers and offsets, at most five in each. The app SHALL validate the selection before it shows an explanation.

#### Scenario: Wrong selection

- **WHEN** the model puts a category whose spending went down into drivers
- **THEN** the run fails as invalid output and no explanation is shown

#### Scenario: Accounts in several currencies

- **WHEN** the selected accounts have EUR and USD units and Settings has no reporting currency
- **THEN** the question gives "Choose accounts in one currency" and nothing is sent

#### Scenario: Nothing leaves the device but identifiers

- **WHEN** the question runs on a cloud route
- **THEN** the request has fact identifiers, kinds, and ranks, and no category name or amount

### Requirement: Native shared trip balance
A trip with two or more people SHALL split each linked expense, less refunds, equally in minor units, with the remainder to the first people, and SHALL keep balances per currency. The balance SHALL count the records that the trip "spent" figure counts: an expense, a fee or a retained deposit, less refunds, dated today or earlier and not excluded from reports. Settle up SHALL propose the fewest transfers and, on confirmation, store them as a settlement of the trip. It SHALL write no ledger transaction.

#### Scenario: Uneven payments
- **WHEN** three people share a trip, you pay 100.00 EUR and the second person pays 20.01 EUR
- **THEN** the shares are 40.01, 40.00, and 40.00 EUR and the balances are 59.99, -19.99, and -40.00 EUR

#### Scenario: Record that the spent figure leaves out
- **WHEN** a linked expense is dated after today or is excluded from reports
- **THEN** the balance and the spent figure both leave it out

#### Scenario: Confirmed settlement
- **WHEN** the proposed transfers are confirmed
- **THEN** every balance is zero and the book has no new record

### Requirement: Native edit conflict
When another change to a record was saved after the editor opened it, the editor SHALL offer "Keep mine" and "Keep the other change". "Keep mine" SHALL save the edit over the newer version; "Keep the other change" SHALL discard the edit.

#### Scenario: Two edits
- **WHEN** one form saves 20.00 EUR and a second form of the same record then saves 30.00 EUR
- **THEN** the second form shows the choice, and "Keep mine" leaves the record at 30.00 EUR

### Requirement: Native waiting-to-sync marker
A record row SHALL show "Waiting to sync" only while a sync transport has marked the record and not confirmed it.

#### Scenario: Confirmation
- **WHEN** the transport confirms a marked record
- **THEN** its row shows no marker

### Requirement: Native bank-file readers
The application SHALL read CSV, TSV, TAB, TXT, XLSX, XLS, OFX, QFX, and QIF files into text tables with stable row identities. A protected workbook, a statement without transactions, a history without records, an empty file, a text file that is not a table, and an unknown type SHALL each fail with their own reason. A text table with no header line SHALL keep its first row and get numbered column names. An OFX account number SHALL NOT be read. A text file that states no character set SHALL be read as UTF-16 when it has a byte order mark or the zero bytes of its ASCII characters on one side of its units, as UTF-8 when its bytes are valid UTF-8, and otherwise as Shift_JIS when it holds Japanese header words or kana, or in the most likely of ISO-8859-2, Windows-1250, Windows-1251, Windows-1252, Windows-1253 and Windows-1257; the map step SHALL offer each other page that can read the bytes, and another choice SHALL NOT change the row identities. Date cells that fit day first and month first SHALL carry a mark, and the map step SHALL name the other pattern. A workbook sheet SHALL be read up to 100,000 rows and 256 columns: the read SHALL stop at the row limit and give no sheet, and a cell past the column limit SHALL NOT be kept. Each workbook part SHALL inflate as a stream into its reader and SHALL NOT be held as a whole. A sheet that the sheet list of a workbook names again SHALL be read once. A workbook with more than 64 sheets SHALL be unreadable. The rows of all sheets of one workbook, each counted at the width of the widest row of its sheet, SHALL NOT pass 4,000,000 cells: a sheet that does not fit SHALL give no sheet, and the sheets that fit SHALL be read. An XLS workbook stream with more than 4,000,000 records SHALL be unreadable. A text file that is not UTF-8 and holds a common Chinese column word SHALL be read as GB18030. A text file that is not UTF-8 and holds a common Thai column word SHALL be read as Windows-874, and only such a file SHALL offer that page. A text file that is not UTF-8 and holds a common Arabic column word SHALL be read as Windows-1256 or ISO-8859-6; the map step SHALL also offer these two pages for another file that they can read. A delimited file or a workbook sheet with a `收/支` column SHALL take the direction of each amount from that column, SHALL leave a row with neither 支出 nor 收入 without an amount, and SHALL state CNY when the file names no currency. ISO-8859-2 SHALL be offered when the bytes hold the Polish letter ą or ś of that page after a letter and no byte of the range 0x80 to 0x9F. A `#` before a column name SHALL NOT change its meaning. An amount cell that ends with `zł` or `PLN`, in any case, SHALL be read only for an account in PLN. When a table has one column for withdrawals, one for deposits and no other amount column, the read SHALL add one column that joins their two names with ` / `, with a minus sign before each withdrawal, and the map step SHALL propose it as the amount. An amount MAY have Indian digit grouping (1,50,000) and a ₹, Rs or INR mark; a ₹ mark SHALL fit only an INR account. An amount column that names only withdrawals or card charges SHALL suggest that positive amounts are expenses, unless most of its amounts are negative.

#### Scenario: Text that is not a table
- **WHEN** the person chooses a text file that holds a letter
- **THEN** the import says that the file has no table and stays on the file step

#### Scenario: Bank statement with two accounts
- **WHEN** an OFX file holds a savings and a card statement
- **THEN** each transaction is one row with its FITID identity, an ISO date, and its amount
- **AND** the rows get the synthetic accounts `Savings 1` and `Card 2` with the types savings and credit

#### Scenario: A QIF split disagrees with the transaction

- **WHEN** a split amount cannot be read or the signed sum differs from a stated total
- **THEN** every part fails validation, the review explains the split total and other transactions remain available
- **AND** if a part fails currency precision or another row check, no other part can post alone

#### Scenario: QIF transfer to another account

- **WHEN** a QIF category or split names `[Destination]` for an outgoing 40.00 EUR and Destination is an account in the book
- **THEN** the import debits the source and credits Destination by 40.00 EUR as one transfer

#### Scenario: Both accounts report the same QIF transfer

- **WHEN** matching debits and credits name each other on the same day for the same amount and currency
- **THEN** each debit pairs with one credit and the preview flags that credit as a possible duplicate
- **AND** an unpaired movement remains available and a posted pair is not offered again

#### Scenario: Workbook with a title row
- **WHEN** an XLSX or XLS sheet has a title row above the header and date-formatted serial cells
- **THEN** the header is the fullest early row and the date cells read as `yyyy-MM-dd`

#### Scenario: Withdrawal column
- **WHEN** a CSV file has the columns 日付, 摘要, 出金 and 入金 and the 出金 cell of a row is 1,200
- **THEN** the map step suggests that positive amounts are expenses, and that row is an expense

#### Scenario: Western text file
- **WHEN** a CSV file holds `Müller Café` in Windows-1252 bytes
- **THEN** the table shows `Müller Café`, and the map step offers the other code pages

#### Scenario: Central European text file
- **WHEN** a CSV file holds `zapłata kartą` in Windows-1250 bytes
- **THEN** the table shows `zapłata kartą`, because `ł` before a letter is a sign in Windows-1252

#### Scenario: A bank file with a withdrawal and a deposit column
- **WHEN** a person imports a file with the columns `Obciążenia` and `Uznania`
- **THEN** the map step proposes the column `Obciążenia / Uznania`, where each withdrawal is negative and each deposit is positive
- **AND** a row with an amount in both columns has no joined amount, so the review shows it as a row with an error
- Test: `NativeImportLanguageTests.separateColumnsBecomeOneSignedAmount`

#### Scenario: Polish text file in ISO-8859-2
- **WHEN** a CSV file holds `Opłata za mięso i masło, gęś` in ISO-8859-2 bytes
- **THEN** the first reading is ISO-8859-2
- Test: `NativeImportPolishTests.polishTextEncodingsAreSuggestedFirst`

#### Scenario: Page that the bytes cannot tell apart
- **WHEN** a CSV file holds `Kavinė Žalia` in Windows-1257 bytes
- **THEN** the first reading is Windows-1252, and the choice of Windows-1257 on the map step shows `Kavinė Žalia`

#### Scenario: UTF-16 without a byte order mark
- **WHEN** a CSV file is UTF-16 in either byte order and has no mark
- **THEN** the table shows its text, and the map step offers no other character set

#### Scenario: Large sheet part
- **WHEN** a workbook has a sheet part of 150,000 rows and a second sheet inside the limits
- **THEN** the read leaves the large part at the row limit without inflating its rest, and the table holds the second sheet

#### Scenario: Day and month in either order
- **WHEN** every date cell of a file fits `dd/MM/yyyy` and `MM/dd/yyyy`
- **THEN** the map step names the pattern with the other order next to the proposed one

#### Scenario: Cells without a reference and ISO date cells
- **WHEN** an XLSX sheet lists its cells without the `r` attribute, or holds a cell of type `d` with `2026-10-03T00:00:00Z`
- **THEN** each cell takes the next column of its row, and the date cell reads as `2026-10-03`

#### Scenario: Sheet list that names one sheet many times
- **WHEN** the sheet list of an XLS or XLSX workbook names the same sheet three times
- **THEN** the table holds that sheet once

#### Scenario: Workbook with too many sheets
- **WHEN** a workbook names 65 different sheets
- **THEN** the read fails as unreadable

#### Scenario: Sheet with one cell in a far column
- **WHEN** a sheet has 20,000 rows and one cell in column 256, and a second sheet has two rows and two columns
- **THEN** the first sheet gives no sheet, because its rows at that width are more than 4,000,000 cells
- **AND** the second sheet is read

### Requirement: Native import evaluation
Mapping and evaluation SHALL create nothing. Each row SHALL be ready, excluded, skipped, a duplicate of an earlier import of the same file, or failed with reasons. A row SHALL go only to an account unit in its own currency. An Account value that matches no open account SHALL plan a new account that the person can create, import into the target account, or skip. When no column gives the account, the map step SHALL ask one time for the account of the file. The only account or the default account SHALL be the proposed answer.

#### Scenario: Several accounts and no account column
- **WHEN** the book has two accounts, no default account, and the file has no account column
- **THEN** the map step asks which account the file is from, and one answer makes each valid row ready

#### Scenario: Currency without an account unit
- **WHEN** a row names an open EUR-only account and the currency USD
- **THEN** the row fails with the currency reason and no rate is used

#### Scenario: Planned account
- **WHEN** two GEL rows name the unknown account `Travel card` of type `card`
- **THEN** one planned credit account in GEL with a zero opening balance on the day before the earliest row is shown

### Requirement: Native import category groups
A category cell `Group:Category` or a Group column SHALL put a new category under the named group. An existing group SHALL be used by name; a missing group SHALL be created as a parent category. An existing category SHALL keep its parent. A new category name that ready rows put under two or more groups SHALL make one category under the group of its first ready row, and the map step SHALL name the other groups.

#### Scenario: New category under a new group
- **WHEN** a row has the category `Travel > Taxi` and neither name exists
- **THEN** the commit creates the group `Travel` and the category `Taxi` under it

#### Scenario: One name under two groups
- **WHEN** ready rows have the new categories `Car:Insurance` and `Home:Insurance`
- **THEN** the plan holds one category `Insurance` under `Car`, and the map step names `Home` as its other group

### Requirement: Atomic native import commit
The selected ready rows, their new accounts, groups, and categories SHALL commit in one reviewed ledger command or not at all. A planned account name that is empty, longer than 40 characters, or equal to another open or planned account SHALL block the commit. A second import of the same file SHALL show its rows as already imported. The rows SHALL import again with new identities only after an explicit Undo import command takes every record of the earlier import. Records that the person moved to Trash one by one SHALL stay imported.

#### Scenario: Import the same file twice
- **WHEN** a file is committed and then opened again
- **THEN** every committed row is already imported and nothing can be committed again

#### Scenario: Every record moved to Trash one by one
- **WHEN** the person moves each record of an import to Trash alone and opens the file again
- **THEN** every row is already imported

#### Scenario: Delete the only imported record
- **WHEN** the person moves the only record of an import to Trash with the ordinary record action and opens the file again
- **THEN** the row stays imported

### Requirement: Durable local store identity

The space, device and owner identifiers of a local store root SHALL be kept in a file inside that root, beside the stores they name. Application preferences SHALL NOT be their only copy. A root without stores SHALL get new identifiers. A root that holds a store but no identity file, or a damaged identity file, SHALL fail closed and SHALL NOT receive new identifiers.

#### Scenario: Later launch keeps the identity

- **WHEN** a fresh store root is opened twice
- **THEN** the second open returns the identifiers that the first open created
- **AND** another root gets different identifiers

#### Scenario: Store without its identity file

- **WHEN** a store root holds a SQLite file but no identity file
- **THEN** opening the root fails
- **AND** no identity file is written

#### Scenario: Damaged identity file

- **WHEN** the identity file has an unknown format
- **THEN** opening the root fails and the file is not replaced

### Requirement: One list of per-book stores

Every per-book store file SHALL come from one list. Book deletion SHALL remove each listed store with its write-ahead log and shared memory files, and restore staging SHALL accept exactly the listed restored stores and the imported sources file.

#### Scenario: Book deletion removes every store

- **WHEN** a local book is deleted
- **THEN** each listed store file and its log files are removed

### Requirement: Read-only ledger reads do not write

A ledger repository that does not allow writes or storage saves SHALL read a store without writing its identity row.

#### Scenario: Read before any writer

- **WHEN** a read-only repository reads a store that has no identity row
- **THEN** the read succeeds without a save
- **AND** a later writable repository creates the identity row with its own store identifier

### Requirement: Record metadata native input completion preserves financial authority

The native Record metadata editors SHALL expose one localized Done confirmation action only while their existing input focus is active. The whole native target SHALL be at least44 by44 points, enabled, hittable and show its complete label. Done SHALL clear only existing focus, dismiss the keyboard and disappear without saving, changing raw values or granting hidden-value access. These editors SHALL NOT contribute a keyboard toolbar host.

#### Scenario: Focus completion keeps the original financial journey

- **WHEN** a person finishes focused input in the selected editor
- **THEN** one native Done activation ends focus while the unfinished editor and exact raw input remain
- **AND** original inline/footer commands, labels, IDs, eligibility, single-dispatch authority, Cancel and failure states remain unchanged
- **AND** exact retained review authority, Retry review, Retry original save and Keep editing remain available under their original predicates
- **AND** existing hidden-value projections and typed-permission revocation remain unchanged
- **AND** the complete original financial/relaunch/recovery assertions and empty SDK runtime-warning array are required for qualification

#### Scenario: Inactive focus and retained failure

- **WHEN** input focus is inactive, a review is retained, or an outcome is failed or unknown
- **THEN** no input Done or keyboard toolbar is contributed without active focus
- **AND** the original financial Review, Save, Retry and cancellation restrictions remain authoritative without a new dispatch or discarded intent
- **AND** complete native labels and targets must remain usable without a font cap or warning waiver

#### Scenario: Existing complete journeys explicitly qualify Done

- **WHEN** an original successful or failed Record metadata journey has real focused note input before its original Review
- **THEN** it captures the original Done bar and synthetic foreground window, checks one complete Done label and a clear enabled44-by44 target, and activates Done exactly once
- **AND** the keyboard and input Done disappear while the exact raw note, entered payee and unfinished editor remain, without a review or saved acknowledgement
- **AND** the complete original financial, retained-review, Keep editing, Discard and relaunch assertions continue without a timeout, route, injection or oracle change
- **AND** this added coverage does not convert the earlier journey pass into observed Done geometry or a new red result

### Requirement: Durable local command acceptance
The application SHALL commit reviewed native financial commands durably and atomically, preserving Core scope, expected revisions, exact values and operation identity. A failed commit SHALL publish no accepted effect. Restart or lost acknowledgement SHALL preserve accepted results and identical replay without duplication. Invalid current-format input SHALL be rejected before mutation.

#### Scenario: Reuse money held after a payment removal
- **WHEN** a reviewed plan release needs money held by an inactive payment
- **THEN** the ledger retires the inactive use on that allocation and records the release in one command
- **AND** restoring the payment cannot spend released money a second time

#### Scenario: Transfer fee and lost acknowledgement
- **WHEN** EUR 100 transfers from an opening of EUR 500 to EUR 100 with an EUR 2 fee and acknowledgement is interrupted after commit
- **THEN** restart and identical retry yield source EUR 398, destination EUR 200 and expense EUR 2 exactly once

#### Scenario: Save failure and stale correction
- **WHEN** storage fails or a correction names a stale expected revision
- **THEN** the accepted ledger remains unchanged and the entered values remain available for correction or retry

#### Scenario: Trusted local calculation read identity
- **WHEN** the configured private local owner reads or commits a budget or financial record
- **THEN** the adapter returns the accepted ledger and its persisted store identity, local principal and access revision from one atomic snapshot
- **AND** reopening retains that identity independently of the author device, another configured owner cannot read or mutate it, and a headerless current-format payload is rejected without assigning new ownership

### Requirement: Record location
A record SHALL refer to at most one saved place of its space. Setting, changing or removing the location SHALL be one correction of the record, and a new place SHALL be saved in the same command. A chosen search result SHALL keep its map position; a typed name without a result SHALL be a place without a map position.

#### Scenario: Two places with one name
- **WHEN** two search results with one name at different positions are chosen for two records
- **THEN** two places are saved and each record keeps its own place

#### Scenario: Remove keeps the saved place
- **WHEN** the location of a record is removed
- **THEN** the record has no place, the saved place stays for other records, and the change survives a relaunch, an archive and a restore

### Requirement: Foreign deposit return cash
A return of a refundable deposit in another currency SHALL move the half-even total of the exact converted shares of the active returns of that deposit, at the cash minor unit, less the cash of the other active returns. The conversion SHALL use the rate that the deposit accepted, direct or as its exact inverse. Core SHALL check this when a command changes the money of a return, and every ledger read SHALL keep active settlements inside the amount and cash of their deposit. A restore SHALL move the restored return to the same difference when that difference is positive.

#### Scenario: Returns close a deposit at an inexact rate
- **WHEN** USD 100 at 0.915 paid EUR 91.50 and returns of USD 33.33, 33.33 and 33.34 are recorded
- **THEN** they move EUR 30.50, 30.49 and 30.51, and the account regains EUR 91.50

#### Scenario: Returns close a deposit at an exact inverse
- **WHEN** USD 100 with an accepted EUR to USD rate of 2 paid EUR 50 and returns of USD 33.33 and 66.67 are recorded
- **THEN** the account regains EUR 50

#### Scenario: Restore keeps the deposit on its cash
- **WHEN** USD 30 at 0.5 paid EUR 15, returns of USD 10.01 and 10.01 each moved EUR 5.00 and went to Trash, a return of USD 9.98 moved EUR 4.99, and both trashed returns are restored
- **THEN** the account regains exactly EUR 15

#### Scenario: Settlements above the deposit
- **WHEN** a ledger holds a return that moves more cash than its deposit took
- **THEN** the ledger is rejected

### Requirement: Bank import account ambiguity
An account name with more than one open match SHALL require an explicit mapping before the row can be committed.

#### Scenario: Two accounts have the same name
- **WHEN** the file names an ambiguous account and the row has no explicit mapping
- **THEN** the row stays unavailable for commit until the person chooses its destination

### Requirement: Bank import amount grouping
A bank import SHALL reject an amount with invalid digit grouping. Groups of three digits and Indian grouping with a comma (1,50,000) are valid.

#### Scenario: Two trailing digits after a group mark
- **WHEN** the amount is `-12 50` and the decimal mark is a full stop
- **THEN** the row has an invalid amount

### Requirement: Bank row recovery identity
A bank import row SHALL have at most one record with financial effect across import generations.

#### Scenario: Overlapping OFX statements

- **WHEN** two statements for the same account unit contain the same bank FITID without a payee or memo
- **THEN** the second occurrence is a duplicate, even if the files differ
- **AND** a different account unit can use that FITID
- **AND** a generated row number identifies a transaction only within its file

#### Scenario: Recover an undone import after reimport
- **WHEN** the same source row was reimported after Undo import
- **THEN** the old record cannot be restored while the new one is effective

### Requirement: Anthropic model discovery

The model list SHALL include eligible Anthropic models whose structured output capability reports support.

#### Scenario: Catalog contains models with different capabilities

- **WHEN** Anthropic lists models with supported, unsupported, and missing structured output capabilities
- **THEN** only the supported models are available for selection.

### Requirement: Credential changes during AI-assisted entry

AI-assisted entry and Ask AI SHALL bind approval to the credential used to send the text. This includes a request to count tokens during AI-assisted entry.

#### Scenario: Credential changes before transmission

- **WHEN** the user reviews a cloud capture and the credential changes before generation or token counting
- **THEN** no reviewed text is sent with the replacement credential and the user can review the current route.

#### Scenario: Key replacement while Ask AI starts a reviewed request

- **WHEN** the user approves an Ask AI request and the credential changes after the readiness check
- **THEN** the request cannot use the replacement credential.

### Requirement: Recoverable provider key changes

If a change to the active credential fails to save, the previous credential SHALL remain usable. A successful removal SHALL disable its use.

#### Scenario: Settings cannot save

- **WHEN** the person replaces or removes an active key and the settings store rejects the write
- **THEN** the previous account remains usable and the app reports the failure.

### Requirement: Key recipient before validation

Veyrandi SHALL reject a recognized key for another provider before transmission and show the destination of the check before the user submits a key.

#### Scenario: Key belongs to another service

- **WHEN** a person enters an identifiable Anthropic key on the OpenAI page
- **THEN** the app sends no credential and identifies the input error.

### Requirement: Provider model response validation

A key check or catalog refresh SHALL accept only a valid model list response from its provider. A malformed response SHALL preserve the last accepted state.

#### Scenario: Invalid response body

- **WHEN** the model service returns an empty body or an invalid list with a successful HTTP status
- **THEN** the app reports failure and keeps the previous credential or catalog.

### Requirement: OpenAI model request compatibility

The OpenAI model picker SHALL offer only models present in the account catalog with a verified request format for Responses and strict JSON output.

#### Scenario: Model-specific request options

- **WHEN** the provider returns models with different reasoning options
- **THEN** each offered model uses compatible request options and other models are omitted.

### Requirement: Model catalog ownership

The list of models SHALL be bound to the credential used to fetch it. A late response for a replaced key SHALL NOT authorize selection or use with the new key.

#### Scenario: Account replacement

- **WHEN** a new key has access to a different set of models
- **THEN** only the new account catalog can confirm or replace its previous model selection.

### Requirement: Model availability in assisted entry

Ask AI and assisted entry SHALL verify the selected model against a current catalog for the active key before offering or using the cloud route.

#### Scenario: Selected model leaves the catalog

- **WHEN** the selected model disappears before the user sends a reviewed cloud entry or asks to count tokens
- **THEN** the app stops the request and keeps the input available.

### Requirement: Credential checks on subsequent transmissions

Each subsequent provider transmission SHALL use the credential approved for the original operation and stop if that credential is no longer active.

#### Scenario: Credential checks on subsequent transmissions

- **WHEN** a provider asks for a retry and the user removes or replaces the key
- **THEN** the client stops before another send.

### Requirement: Complete provider catalog pagination

A paginated refresh SHALL succeed only when the provider reports the end of the list.

#### Scenario: Complete provider catalog pagination

- **WHEN** a continuation repeats or remains after the page limit
- **THEN** the app reports an incomplete refresh and preserves the last complete catalog.

### Requirement: Concurrent refresh for one credential

A late refresh SHALL preserve a newer accepted catalog for the same credential. Consumers SHALL use the accepted catalog.

#### Scenario: Concurrent refresh for one credential

- **WHEN** an older refresh completes after a newer one
- **THEN** the picker and routing use the newer result.

### Requirement: Recoverable cleanup after key activation

Once new credentials are active, a failure to remove the old secret SHALL preserve the new connection and allow cleanup to resume.

#### Scenario: Recoverable cleanup after key activation

- **WHEN** the old Keychain entry cannot be removed after the replacement settings are saved
- **THEN** the app continues to configure the new account and can remove the unused secret later.

### Requirement: Model selection under a spending limit

The app SHALL use verified tariffs for supported models when available and explain an unknown price before selection with an active spending limit.

#### Scenario: Model selection under a spending limit

- **WHEN** a model has no verified price and a monthly limit is active
- **THEN** the app prevents selection for that limit and identifies the missing price.

### Requirement: Saved statement comparison
A confirmed statement comparison SHALL preserve its cutoff, currency, statement value, ledger value and read generation with its optional adjustment.

#### Scenario: Saved statement comparison
- **WHEN** a user confirms a statement that matches the book
- **THEN** the saved comparison survives reopening without a cash movement

### Requirement: Causal ledger edits and comparisons

The ledger SHALL accept a valid next revision across a backward clock change and allow a person to compare competing record values in either time order.

#### Scenario: Earlier time on the next revision

- **WHEN** the expected revision matches and the observed clock precedes the previous update
- **THEN** the event retains a nondecreasing update time and the journal retains the supplied command time

#### Scenario: Earlier competing edit

- **WHEN** the rejected edit predates the accepted edit
- **THEN** the conflict comparison supplies both versions

### Requirement: Gross activity and linked operations

The ledger SHALL include effective excluded records in gross period activity and exclude them from reports. A linked transfer SHALL commit both sides together. A refund allocation SHALL preserve exact coverage for each covered purchase.

#### Scenario: Excluded expense

- **WHEN** an effective expense is excluded from reports
- **THEN** gross activity retains its movement and the report omits it

#### Scenario: An incomplete pair

- **WHEN** either side of a linked transfer fails validation
- **THEN** neither book has a new transfer

### Requirement: Use a ChatGPT plan for text analysis

Ask AI SHALL use the selected account and model only after verified OAuth and granted plan permission. It SHALL send reviewed context directly to OpenAI, wait for completed structured output and keep plan usage separate from API charges.

#### Scenario: Complete a plan request

- **WHEN** the user authorizes plan usage, selects a supported account model and sends reviewed text
- **THEN** Ask AI validates the completed response and identifies the ChatGPT plan as its funding source

#### Scenario: Authorization or inference fails

- **WHEN** authorization is declined, the session changes, usage is exhausted or the stream stops early
- **THEN** the app leaves the question available and does not retry it with an API key

#### Scenario: Disconnect

- **WHEN** the user disconnects the account
- **THEN** local plan access stops and the app reports an unconfirmed remote revocation

### Requirement: Trip settlement cutoff
Trip balances SHALL include only expenses and settlements through the selected financial day.

#### Scenario: Trip settlement cutoff
- **WHEN** a settlement falls one day after the balance date
- **THEN** the amount stays due until the settlement date

### Requirement: Store files hold file protection on the Mac

On a Mac volume that supports file protection, each store file of a book, with its write-ahead log and shared memory files, and each book folder SHALL hold a file protection class other than none. The app SHALL repair a file that has no class when it opens the store and SHALL fail the open when the class cannot be set. On a volume that does not support file protection the app SHALL open the store with no class.

#### Scenario: Store file with no class

- **WHEN** the Mac app opens a book whose store file has no protection class on a volume that supports file protection
- **THEN** the store file holds a protection class after the open

#### Scenario: Volume without file protection

- **WHEN** the book is on a volume that does not support file protection
- **THEN** the app opens the book

### Requirement: Review a native transaction before save

Native entry SHALL distinguish hidden amounts from zero, show the exact amount before save, and keep direction private in hidden mode. It SHALL identify an incompatible category at the field, group the reason with the available actions, keep the other input and require a valid selection or no category before saving a record or a template.

#### Scenario: Private repeat
- **WHEN** amounts are hidden
- **THEN** Add does not expose indistinguishable repeats and a filled amount and its confirmation reveal neither the amount nor its direction outside active input

#### Scenario: Large amount
- **WHEN** the person finishes a large amount with accessibility text
- **THEN** all digits and the currency are available before save without truncation

#### Scenario: Switch to income
- **WHEN** an expense category does not apply to income
- **THEN** the person can clear or replace it at the field without losing the amount or account

#### Scenario: Return to the original type
- **WHEN** the person switches back before changing the category
- **THEN** the original category stays selected and the conflict disappears

#### Scenario: Replace a category
- **WHEN** the selected category does not apply and amounts are visible
- **THEN** the form names the category if known and offers the compatible shortcuts, full picker and clear action together

### Requirement: Distinct native entry and edit actions

Add SHALL prioritize entry methods and identify the payer for income. Quick entry SHALL group the amount with its currency when known, put the visible payee or payer directly below the amount and show the account and common fields. Edit SHALL keep the existing record as its target. Both SHALL protect unsaved input and keep the form usable on iPhone and iPad.

#### Scenario: Choose and enter
- **WHEN** the person opens Add with history and starts quick entry
- **THEN** the methods precede history and the person can choose a category and date without opening extra details

#### Scenario: Start with the amount
- **WHEN** a person opens a blank quick entry
- **THEN** the amount has focus and the person can enter it before choosing the account

#### Scenario: Catalog access
- **WHEN** a category or counterparty is missing
- **THEN** a writer can add a suitable item without losing the draft and can find the selected category on return

#### Scenario: Edit a record
- **WHEN** a person opens Edit
- **THEN** a clean form can close immediately, a changed form protects unsaved input, and a successful edit offers no creation action

#### Scenario: Return to the form from a choice
- **WHEN** a person types an amount, opens the payee, category, currency or rate choice and goes back
- **THEN** the keypad is closed, the amount is unchanged, and Save, the date and the other details can be reached

#### Scenario: Wide keyboard layout
- **WHEN** a person enters an amount on iPad
- **THEN** the keyboard leaves the type and account visible and the save bar follows the form width

#### Scenario: Change the type of a repeated record
- **WHEN** a person repeats an expense or income, changes its type and selects a valid category
- **THEN** Save applies the category to the new record of the chosen type and leaves the source record intact

### Requirement: Choose an entry method by task

Add SHALL separate manual entry from automatic field entry and identify the save destination as context. Each method SHALL open in one tap without a selection step or a horizontal swipe. A method that cannot run SHALL show its state and open the reason on tap.

#### Scenario: Choose a method on a phone
- **WHEN** a person opens Add with all six methods available at the default text size
- **THEN** the medium sheet offers two manual cards and four input sources with distinct names and no icons for the methods

#### Scenario: Read large text
- **WHEN** a person opens Add with accessibility text
- **THEN** the sheet expands and the person can reach each complete method name by vertical scrolling

#### Scenario: Microphone access is off
- **WHEN** the person taps the voice option marked with the microphone state
- **THEN** the sheet offers the reason and other input methods without starting a recording

### Requirement: Currency-bound transfer entry
The editor SHALL invalidate the received amount and quote when the destination currency changes. A saved transfer SHALL disclose the debit, credit and fee with their currencies and respect hidden amounts. The form SHALL show the source and the destination account together, before the amounts, and SHALL refuse the same account on both sides. On iPhone and iPad a transfer between two currencies SHALL need only the sent and the received amount; the app SHALL derive the rate under `docs/numerical-contracts.md` and show it.

#### Scenario: Two amounts are sufficient
- **WHEN** a person moves EUR 35 to a GEL account and enters GEL 107.77 as received
- **THEN** Save is available with no rate field, and the record holds both exact amounts

#### Scenario: Received amount that gives no rate
- **WHEN** the received amount on iPhone or iPad cannot be read, is zero, or gives no rate with the sent amount
- **THEN** Save is not available and the form shows the reason under the received amount, unless amounts are hidden

#### Scenario: Correct an amount of a transfer
- **WHEN** a person edits a transfer and changes one of its amounts
- **THEN** the app derives a new rate, and an edit that keeps both amounts keeps the accepted rate

#### Scenario: Same account on both sides
- **WHEN** the source and the destination are the same account
- **THEN** the form asks for two different accounts and Save is not available

#### Scenario: Replace a destination
- **WHEN** a person changes USD 100 to EUR 90 at 0.90 to a GEL destination
- **THEN** the source stays and saving requires fresh received terms even after draft recovery

#### Scenario: Transfer receipt
- **WHEN** USD 100 buys EUR 90 with a USD 2 fee
- **THEN** confirmation accounts for the full USD 102 debit and EUR 90 credit and identifies the fee

### Requirement: Indexed operation identity
A book SHALL resolve a submitted operation by identity without a full history scan and SHALL preserve the original outcome across reopen.

#### Scenario: Recover an acknowledgement
- **WHEN** an accepted expense is submitted again after reopen
- **THEN** an identical request returns its receipt once and a changed request with that identity fails

### Requirement: Bind draft terms to the actual currency
A transfer draft SHALL retain the currency of its received amount. The app SHALL reject a stale quote even if the account unit keeps its ID.

#### Scenario: Currency changes while the draft is paused
- **WHEN** an unused destination changes currency before the transfer resumes
- **THEN** the person must enter new terms and can keep the source amount and fee

### Requirement: Scope the outcome of review cancellation
A receipt SHALL establish success only for a review in the same store and for the same owner.

#### Scenario: Matching command in another store
- **WHEN** the person discards a retained review from another store with a matching local receipt
- **THEN** only that review is discarded and the local receipt stays intact

### Requirement: Resume a prepared entry and keep recent entries current
The ledger SHALL distinguish an accepted operation from a missing review and keep recent entries in financial order across changes.

#### Scenario: Save in progress
- **WHEN** a person saves a record and the first answer of the store is pending
- **THEN** the form shows no retry, no outcome notice and no edit conflict and no duplicate hint for the record itself, and its category chips keep their order

#### Scenario: Unknown outcome
- **WHEN** the store gives no outcome for a save, or a draft resumes with a prepared command that is not accepted
- **THEN** the form shows the outcome notice with the retry until the outcome is known

#### Scenario: Finished edit
- **WHEN** an edit is accepted while Transactions is visible next to the record
- **THEN** Transactions shows no draft for that edit

#### Scenario: Two parts of a split
- **WHEN** a person splits a record in two parts on iPhone or iPad, types the amount of one part and closes the keypad
- **THEN** an empty second part gets the amount that is left, and a part that already has an amount does not change

#### Scenario: Interrupted preparation
- **WHEN** a draft was stored before its review and the book changed
- **THEN** a verified unaccepted draft allows a fresh review or discard and an uncertain outcome cannot cause a duplicate

#### Scenario: Long entry history
- **WHEN** the person adds, edits or removes a record
- **THEN** recent entries reflect the change without sorting the whole history on each request

### Requirement: Revision-bound projections and retries

Clients SHALL reuse the operation identity until the outcome is known and display projections from a consistent revision.

#### Scenario: Revision-bound projections and retries

- **WHEN** a save succeeds but its acknowledgement fails and the client retries
- **THEN** the book holds one operation and its balances include its effect once

### Requirement: A refund follows the split of its record
When a person splits an expense, or undoes its split, each active refund that is linked only to that expense SHALL take the new category shares of the expense in the same command. Refunds SHALL take their shares in date order, from the amount linked to the expense, as the refund form does. A refund that has its own category, on an expense that has none, SHALL keep it. The order of a refund and a split MUST NOT change any category total or budget.

#### Scenario: Refund before the split
- **WHEN** an expense of 130.80 in Food is refunded in full and then split into 100.00 Food and 30.80 Home
- **THEN** Food and Home each total 0.00, the same as when the split comes before the refund
- Test: `NativeRefundSplitOrderTests.aRefundBeforeASplitGivesTheSameCategoryTotalsAsASplitBeforeARefund`

#### Scenario: Undo of the split
- **WHEN** that split is undone
- **THEN** the refund returns to Food alone and Food totals 0.00
- Test: `NativeRefundSplitOrderTests.undoingTheSplitReturnsTheRefundToTheOneCategoryOfTheRecord`

#### Scenario: Two small refunds
- **WHEN** an expense of 1.00 in Food gets two refunds of 0.01 and is then split into 0.50 Food and 0.50 Home
- **THEN** Home totals 0.49 and Food totals 0.49, the same as when the split comes first
- Test: `NativeRefundSplitOrderTests.twoSmallRefundsBeforeASplitShareTheCentsAsTheyDoAfterIt`

#### Scenario: A refund with its own category
- **WHEN** an expense with no category has a refund of 20.00 in Food and is then split into two parts with no category
- **THEN** the refund stays in Food
- Test: `NativeRefundSplitOrderTests.aRefundKeepsItsOwnCategoryWhenTheRecordHasNone`
