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
Balance queries SHALL add effective non-trashed movements on or after the opening and at or before the financial cutoff. Missing pre-anchor basis SHALL remain unknown. Refund allocations SHALL preserve received cash, cap allocation at received amount and expose excess against the original purchase.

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
An import mapping SHALL name a supported date format, a decimal separator, and columns for typed fields that include date and amount. Column names SHALL be non-blank after trimming and unique across fields. The supported date formats SHALL be year-month-day with hyphens, day.month.year, day/month/year, month/day/year and year/month/day with slashes.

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
The annotations of an event accepted from a reviewed draft SHALL carry the draft review note. Report exclusion SHALL be on when the draft review sets it or when the matched classification rule action sets it. An explicit exclusion from either source wins, and no source can turn exclusion off for the other.

#### Scenario: Draft review excludes
- **WHEN** a draft review sets report exclusion and the matched rule does not
- **THEN** the accepted annotations are excluded from reports

#### Scenario: Rule excludes
- **WHEN** a draft review does not set report exclusion and the matched rule action does
- **THEN** the accepted annotations are excluded from reports

#### Scenario: Neither excludes
- **WHEN** neither the draft review nor the matched rule sets report exclusion
- **THEN** the accepted annotations are not excluded and carry the note
