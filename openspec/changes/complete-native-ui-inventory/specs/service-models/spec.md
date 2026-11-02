## ADDED Requirements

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

### Requirement: Scoped native settings
Native Settings SHALL expose appearance, entry defaults, currencies/rates, language/region, notifications, data/backup, membership, sync, connections and AI settings with their correct person or space ownership. Positive actions SHALL use their actual services, distinguish local from remote outcomes and preserve authority boundaries.

#### Scenario: Persist preferences
- **WHEN** the user changes appearance, language and the default account and relaunches
- **THEN** the chosen settings remain within their declared scope, and hidden presentation follows its explicit lifetime policy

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
