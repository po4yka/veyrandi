# 0027. Decisions in Ledger

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### VeyrandiApplication: Account management

- `addUnit` adds records only, so it expects no revision. A duplicate currency still conflicts. (`Sources/VeyrandiApplication/Ledger/NativeAccountManagement.swift`)

### VeyrandiApplication: Archived categories

- An archived category is not offered for new records. A rule can keep one but not take one. (`Sources/VeyrandiApplication/Ledger/NativeRulePreparation.swift`)
- An archived category is not offered for new records. A template can keep one but not take one. (`Sources/VeyrandiApplication/Ledger/NativeTemplatePreparation.swift`)

### VeyrandiApplication: Balance history

- `balance` is the exact amount and the source of every shown and spoken text. `plotted` is geometry only. (`Sources/VeyrandiApplication/Ledger/NativeBalanceHistory.swift`)
- `isCurrent` marks the month of today, the current period of the trend line (DESIGN.md section 5). That line segment is tinted, heavier, and ends with a dot. (`Sources/VeyrandiApplication/Ledger/NativeBalanceHistory.swift`)
- `NativeBalanceHistory` is a daily series in the unit currency with no conversion. Its last point equals `LedgerBook.balance(for:asOf:)` for today. Rows hold `Money` only. The view formats every shown and spoken amount. (`Sources/VeyrandiApplication/Ledger/NativeBalanceHistory.swift`)
- `opening` is the amount of the opening record at the start of its date, before any movement on that date. The first point is the end of that day, so it can differ. (`Sources/VeyrandiApplication/Ledger/NativeBalanceHistory.swift`)
- `make` leaves out trashed events, movements of other units, and records dated before the opening or after today. It throws for a unit the book does not hold, as `LedgerBook.balance(for:asOf:)` does. (`Sources/VeyrandiApplication/Ledger/NativeBalanceHistory.swift`)

### VeyrandiApplication: Deposits

- A refundable deposit leaves cash once and creates exposure. A return brings cash back without income. A retention moves no cash and becomes cost. Both use the original account, currency, and accepted conversion basis, which a missing current rate cannot revalue. (`Sources/VeyrandiApplication/Ledger/NativeDeposit.swift`)
- A new amount is a correction. The settlement keeps its tags, its exclusion, and its own note. (`Sources/VeyrandiApplication/Ledger/NativeDeposit.swift`)

### VeyrandiApplication: Ledger repository

- `LedgerRepository` is the scoped durable write seam of the host app. A returned application has already been saved. (`Sources/VeyrandiApplication/Ledger/LedgerRepository.swift`)
- The adapter publishes the financial result and the trusted calculation read from one atomic snapshot. (`Sources/VeyrandiApplication/Ledger/LedgerRepository.swift`)

### VeyrandiApplication: Places

- A record refers to a place, not to a name, so two places with one name stay apart. (`Sources/VeyrandiApplication/Ledger/NativeRecordPlace.swift`)
- `resolve` tries in order: the chosen saved place, the saved place of the chosen result, the current place when its name was retyped, and the one saved place with this name. (`Sources/VeyrandiApplication/Ledger/NativeRecordPlace.swift`)

### VeyrandiApplication: Record actions

- A refund never stays without its purchase. The ledger keeps a settlement inside its deposit. (`Sources/VeyrandiApplication/Ledger/NativeRecordActions.swift`)
- A restored record must stay visible. Restore also brings back the archived accounts and categories that it names. (`Sources/VeyrandiApplication/Ledger/NativeRecordActions.swift`)
- Active refunds and settlements go with their source. One already in Trash stays in its own group. (`Sources/VeyrandiApplication/Ledger/NativeRecordActions.swift`)
- `revert` returns the prior content only while the record is still the edited version. (`Sources/VeyrandiApplication/Ledger/NativeRecordActions.swift`)
- `trashGroup` finds the Trash group that holds exactly these records, so an Undo restores what this action moved and no more. (`Sources/VeyrandiApplication/Ledger/NativeRecordActions.swift`)
- The in-place fields of the record page and the batch Edit of Select mode share one atomic correction. (`Sources/VeyrandiApplication/Ledger/NativeRecordEdit.swift`)
- A tag archived later can stay on a record that already has it. (`Sources/VeyrandiApplication/Ledger/NativeRecordEdit.swift`)
- Only a record with one expense, income, or refund part can change. Other purposes keep their fixed meaning. (`Sources/VeyrandiApplication/Ledger/NativeRecordEdit.swift`)

### VeyrandiApplication: Record split

- Owner decision 2026-11-08: a split part can name another account of the person. Such a part is not spending and has no category. (`Sources/VeyrandiApplication/Ledger/NativeRecordSplit.swift`)
- Owner decision 2026-11-08: a split part can name another account of the person. Such a part is not spending and has no category. (`Sources/VeyrandiApplication/Ledger/NativeRecordSplit.swift`)
- A split classifies parts of one component and stays one record, so Trash, reports, and the account keep one total. The first part keeps the original classification identity and evidence links. A transfer part becomes a transfer principal to the other account. (`Sources/VeyrandiApplication/Ledger/NativeRecordSplit.swift`)
- `original` reads the classification before the split from retained history. A record first saved as a split has none, so its whole amount takes the category of the first part. (`Sources/VeyrandiApplication/Ledger/NativeRecordSplit.swift`)
- Owner decision 2026-11-08: a split part can move money to another account of the person. The expense keeps its identity, movement, and spending parts. The purchase account keeps one total. (`Sources/VeyrandiApplication/Ledger/NativeRecordSplitTransfer.swift`)
- Linked refunds must stay within the spending that is left. (`Sources/VeyrandiApplication/Ledger/NativeRecordSplitTransfer.swift`)

### VeyrandiApplication: Reviewed commands

- `NativeCancelledLedgerCommand` is immutable local cancellation evidence. Imported copies never enter an active cancellation store. (`Sources/VeyrandiApplication/Ledger/NativeCancelledLedgerCommand.swift`)
- Catalog edits use the same exact command, authority, and replay boundary as financial edits. (`Sources/VeyrandiApplication/Ledger/NativeCatalogPreparation.swift`)
- The native host serializes reviewed execution and cancellation with the actual ledger source. (`Sources/VeyrandiApplication/Ledger/NativeReviewedCommandExecutor.swift`)
- `cancelLostReview` checks the receipt under the store lock. An accepted command is `.saved`. A command with no receipt gets a durable cancellation, so it never runs, and is `.discarded`. Other states throw. (`Sources/VeyrandiApplication/Ledger/NativeReviewedCommandExecutor.swift`)
- Retained review data is not execution authority. The host must check the current trusted basis before dispatch. (`Sources/VeyrandiApplication/Ledger/NativeReviewedLedgerCommand.swift`)
- The current-format codec uses this initializer. Importing the value never dispatches it. (`Sources/VeyrandiApplication/Ledger/NativeReviewedLedgerCommand.swift`)

### VeyrandiCore: Accounts

- Account.init rejects liquidFunding true for credit and investment accounts. Readers need no account type check. (`Sources/VeyrandiCore/Domain/Records/Journal/AccountModels.swift`)
- inTotals false keeps the account and its records out of the account total and net worth. It moves no money. (`Sources/VeyrandiCore/Domain/Records/Journal/AccountModels.swift`)

### VeyrandiCore: Bank import

- The prior-import key is the source content digest plus the row identity inside that source. Equal row numbers in different files never match. (`Sources/VeyrandiCore/Domain/Records/Journal/CaptureModels.swift`)
- bankImportRow is a stable source identity across attempts to import one bank-file row. (`Sources/VeyrandiCore/Domain/Records/Journal/LedgerEvent.swift`)
- The origin of an event names the agent grant that added it. No origin means that the person entered the record. The book keeps the origin of the first save: a later command does not add, change, or remove it, so an agent that changes a record of the person gives it no mark, and the edit builders do not carry the origin. (`Sources/VeyrandiCore/Domain/Ledger/LedgerCommandWorkingRead.swift`)
- An origin of a history import adds the import, the source kind and label, a quote, and the fields that the agent inferred. A later command of the person that changes the value of an inferred field (the set of categories, the set of counterparties, the set of kinds, or the date) removes that field from the set; the rest of the origin stays. A command with an agent receipt keeps the set, because its value is also a guess of a model. The core applies the rule, so no edit builder carries it. (`Sources/VeyrandiCore/Domain/Ledger/LedgerCommandWorkingRead.swift`)

### VeyrandiCore: Capture drafts

- Only purposes whose money direction follows from the purpose can be drafted. A draft has one account unit and one positive amount. (`Sources/VeyrandiCore/Domain/Records/Journal/CaptureModels.swift`)

### VeyrandiCore: Classification

- Expense, fee, refund and outgoing interest components take expense categories. Income and incoming interest take income categories. Every other purpose takes no category. (`Sources/VeyrandiCore/Domain/Records/Journal/ClassificationModels.swift`)
- A new category gets the first unused color in table order. When all are used, it gets the least used color, first in table order on a tie. (`Sources/VeyrandiCore/Domain/Records/Journal/ClassificationModels.swift`)
- Tag links are unique per target and not repeated at a lower level. The levels are event, component, split. (`Sources/VeyrandiCore/Domain/Records/Journal/ClassificationModels.swift`)
- A lower rule rank wins, as for budget rules. Funding priority orders the other way: higher first. (`Sources/VeyrandiCore/Domain/Records/Journal/ClassificationModels.swift`)
- Rules of equal rank merge. Tags are united, exclusion is on when any action is on, and categories and account units must agree or be absent. Otherwise the result is a conflict. (`Sources/VeyrandiCore/Domain/Records/Journal/ClassificationModels.swift`)

### VeyrandiCore: Command identity

- Command equality ignores the order of expected revisions. The targets are unique, so the revisions form a mapping. (`Sources/VeyrandiCore/Domain/Ledger/CommandRecoveryModels.swift`)

### VeyrandiCore: Debt settlements

- Settlement links change only through their separate reviewed command. (`Sources/VeyrandiCore/Domain/Ledger/LedgerCommandWorkingReadDebt.swift`)
- The cash of a reversed repayment returns only through a new reviewed repayment. Trash cannot restore it alone. (`Sources/VeyrandiCore/Domain/Ledger/LedgerCommandWorkingReadDebt.swift`)

### VeyrandiCore: Deposit returns

- Exact converted shares of one deposit are summed and quantized once, half even at the cash minor unit. The returns of a whole deposit then move exactly the cash it took. Each return records the difference from the other returns. A command checks this, not a read, because Trash removes a return with its rounding. (`Sources/VeyrandiCore/Domain/Ledger/DepositReturnCash.swift`)
- A command that changes a foreign return states the cash of next at the rate of the deposit. Plan settlements read the rate of the return. (`Sources/VeyrandiCore/Domain/Ledger/DepositReturnCash.swift`)
- A restored return takes up what the other returns changed while it was in Trash. Their cash stays on the exact total. A return that would then move no cash keeps its cash, and the deposit limits decide. (`Sources/VeyrandiCore/Domain/Ledger/DepositReturnCash.swift`)
- Settlements of a deposit stay inside its amount and cash. Trash can only lower both totals. (`Sources/VeyrandiCore/Domain/Ledger/DepositReturnCash.swift`)
- The return of a foreign deposit needs the other returns of that deposit. DepositReturnCash validates it. (`Sources/VeyrandiCore/Domain/Records/Journal/LedgerEventValidation.swift`)

### VeyrandiCore: Deposits

- A retained deposit moves no money. Nothing converts it. (`Sources/VeyrandiCore/Domain/Records/Journal/LedgerEventValidation.swift`)
- A retained deposit reclassifies money that its deposit exposure already took. It moves none. (`Sources/VeyrandiCore/Domain/Records/Journal/LedgerEventValidation.swift`)

### VeyrandiCore: Draft review

- Report exclusion is on when the review or the matched rule action sets it. An explicit exclusion wins and nothing can switch it off. (`Sources/VeyrandiCore/Domain/Records/Journal/DraftReviewDetails.swift`)

### VeyrandiCore: Exchange rates

- Consumers select a rate dated on or before the financial date. A later rate would be invisible, so it is rejected. (`Sources/VeyrandiCore/Domain/Records/Journal/LedgerEventValidation.swift`)
- A deposit keeps the rate that it accepted, also as an exact inverse. Another entry stores its direct rate. (`Sources/VeyrandiCore/Domain/Records/Journal/LedgerEventValidation.swift`)

### VeyrandiCore: Funding

- A linked goal transfer earlier in the same command adds its cash to the read. Nothing else can. (`Sources/VeyrandiCore/Domain/Ledger/LedgerCommandWorkingReadFunding.swift`)
- A reviewed received-cash assignment reads the accepted cash snapshot. It does not read new effects of its command. (`Sources/VeyrandiCore/Domain/Ledger/LedgerCommandWorkingReadFunding.swift`)
- One plan use can draw on several allocations. Plan uses therefore travel together and with nothing else. (`Sources/VeyrandiCore/Domain/Ledger/LedgerCommandWorkingReadFunding.swift`)
- A goal release goes through the funding engine. A protected or minimum-reserve release therefore still needs its confirmation. (`Sources/VeyrandiCore/Domain/Ledger/LedgerCommandWorkingReadGoalRelease.swift`)
- One confirmation covers a protected assignment and a reduction below the goal minimum reserve. (`Sources/VeyrandiCore/Domain/Ledger/LedgerCommandWorkingReadGoalRelease.swift`)

### VeyrandiCore: Investments

- A distribution states its received cash. A plain edit may not change the money of that event. (`Sources/VeyrandiCore/Domain/Ledger/LedgerCommandWorkingRead.swift`)
- Only the opening lot changes. Lots of reversed trades and removed correction lots stay as they are. (`Sources/VeyrandiCore/Domain/Ledger/LedgerCommandWorkingReadInvestmentOpening.swift`)
- The cash of a reversed trade or distribution returns only through a reviewed command. Trash cannot restore it alone. (`Sources/VeyrandiCore/Domain/Ledger/LedgerCommandWorkingReadReversal.swift`)
- The cash of an effective distribution stays while the distribution does. Trash cannot remove it alone. (`Sources/VeyrandiCore/Domain/Ledger/LedgerInvestmentValidation.swift`)

### VeyrandiCore: Ledger commands

- A trash group takes the ID of the command result. A command can therefore hold only one removal. (`Sources/VeyrandiCore/Domain/Ledger/LedgerCommandExecution.swift`)
- A record with funding uses or plan links can be removed. The uses and links stay stored. While the record has no financial effect, they do not count and each read shows them as a gap. (`Sources/VeyrandiCore/Domain/Ledger/LedgerCommandRecovery.swift`)
- upsert replaces the element with the same ID in place, so list order does not depend on edit history. (`Sources/VeyrandiCore/Domain/Ledger/LedgerCommandWorkingRead.swift`)
- Pre-command history protects a unit currency whatever the order of operations. An earlier operation that rewrites an opening or event cannot hide the cause behind a currency mismatch. (`Sources/VeyrandiCore/Domain/Ledger/LedgerCommandWorkingRead.swift`)

### VeyrandiCore: Ledger events

- A zero AccountMovement amount is the neutral movement of a retained deposit. It names the unit that held the deposit and moves no money. LedgerEvent requires every other movement to be nonzero. (`Sources/VeyrandiCore/Domain/Records/Journal/LedgerEvent.swift`)

### VeyrandiCore: Ledger projection

- Every event stays listed, so a trash or restore changes the manifest. Each entry carries the selected date. (`Sources/VeyrandiCore/Domain/Ledger/LedgerProjection.swift`)

### VeyrandiCore: Ledger validation

- A committed journal result names every explicit target of its command. A restore names its events through the trash entry, which the restore removes, so only other operations count. (`Sources/VeyrandiCore/Domain/Ledger/LedgerBookConsistency.swift`)
- The sum of magnitudes bounds every partial signed sum of a unit. A representable bound proves that each balance and activity total can be computed. (`Sources/VeyrandiCore/Domain/Ledger/LedgerBookValidation.swift`)
- Currencies are sorted so that the first reported error does not depend on hash order. (`Sources/VeyrandiCore/Domain/Records/Journal/LedgerEventValidation.swift`)
- Offsetting movements on one unit net out. They cannot stand for a second side. (`Sources/VeyrandiCore/Domain/Records/Journal/LedgerEventValidation.swift`)

### VeyrandiCore: Storage

- LedgerBook is a complete value read. An adapter must persist an applied replacement atomically. (`Sources/VeyrandiCore/Domain/Ledger/LedgerBook.swift`)

### VeyrandiCore: Subscriptions

- Permanent delete applies to an archived subscription only. A deleted subscription never changes. (`Sources/VeyrandiCore/Domain/Ledger/LedgerCommandWorkingReadSubscription.swift`)

### VeyrandiCore: Sync

- rebased reapplies the same operations under a new operation ID and the current revisions. A person keeps a version that the fixed sync order rejected. The book still checks every operation. (`Sources/VeyrandiCore/Domain/Ledger/LedgerCommandRebase.swift`)

### VeyrandiPersistence: Account opening

- The account opening rule applies to the snapshot amount. The snapshot does not name its account, so the currency is not checked. (`Sources/VeyrandiPersistence/Ledger/LedgerWireHistory.swift`)

### VeyrandiPersistence: Reviewed commands

- A sync rebuild raises the access generation, so such a review can never run and must stay discardable. A review of another store or person can never run here either, because execute refuses its identity. (`Sources/VeyrandiPersistence/Ledger/Repository/SwiftDataReviewedCommandExecutor.swift`)
- The receipt is read before the cancellation. Sync keeps a command that a rebuild rejected and tries it again, so a command that ran here can get its receipt back after its lost review was cancelled. (`Sources/VeyrandiPersistence/Ledger/Repository/SwiftDataReviewedCommandExecutor.swift`)
- The pointer of a form can carry an older store generation than the review that was cancelled. (`Sources/VeyrandiPersistence/Ledger/Repository/SwiftDataReviewedCommandExecutor.swift`)
- Only this store can prove that no receipt exists. A lost review of another store keeps the refusal. (`Sources/VeyrandiPersistence/Ledger/Repository/SwiftDataReviewedCommandExecutor.swift`)
- The cancellation rows belong to this store and person, so this removal writes none. Without the review and with another identity, the command still cannot run. (`Sources/VeyrandiPersistence/Ledger/Repository/SwiftDataReviewedCommandExecutor.swift`)
- No receipt exists under the store lock, so the command has no financial outcome. For a lost review, the cancellation is the proof, and execute refuses this operation from now on. (`Sources/VeyrandiPersistence/Ledger/Repository/SwiftDataReviewedCommandExecutor.swift`)
- The cancellation is durable before the review is removed. A failed removal cannot revive execution. (`Sources/VeyrandiPersistence/Ledger/Repository/SwiftDataReviewedCommandExecutor.swift`)

### VeyrandiPersistence: Storage

- The operation is durable at this point. A failure after it leaves the prior result discoverable. (`Sources/VeyrandiPersistence/Ledger/Repository/SwiftDataLedgerRepository.swift`)

### VeyrandiPersistence: Storage concurrency

- The host app is the only cross-process writer. Instances in this process share one store critical section. (`Sources/VeyrandiPersistence/Store/LedgerStoreGate.swift`)
- The synchronous helpers are called only while the ordered ledger, review and cancellation gates are held. (`Sources/VeyrandiPersistence/Ledger/NativeCancelledCommandDisk.swift`)

### VeyrandiPersistence: Sync

- The orders column holds the sync order of each journal command. It is empty for a book that never had one, such as a restored book. The journal position then gives the order. (`Sources/VeyrandiPersistence/Ledger/Repository/SwiftDataLedgerRepository.swift`)
- The access check is nil for a store that is never shared. A merge from sync does not pass this check, because iCloud already decided. (`Sources/VeyrandiPersistence/Ledger/Repository/SwiftDataLedgerRepository.swift`)

### VeyrandiPersistence: Sync rebuild

- A rebuilt book can repeat an earlier store generation, so the store generation orders reads only inside one access generation. (`Sources/VeyrandiPersistence/Ledger/StoredLocalLedgerIdentity.swift`)
