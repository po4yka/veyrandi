## ADDED Requirements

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
A deposit exposure component and a retained deposit component SHALL have only outgoing movements. A deposit return component SHALL have only incoming movements. The ledger records a retained deposit as a debit on the unit that held the retained money. It does not create a cash-neutral form. A booking of a retained deposit on a unit that the original exposure already reduced MUST be treated as a second reduction of that unit.

#### Scenario: Exposure, return and retention
- **WHEN** a 500 exposure leaves cash, a 300 return enters cash, and a 200 retention is debited from a separate deposit-holding unit
- **THEN** each event is accepted and the cash balance changes by -500 and then +300 only
- **AND** a retained deposit with a positive movement is rejected as a debit component direction error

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
