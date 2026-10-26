## ADDED Requirements

### Requirement: Native category and tag management
The app SHALL let the person create, edit, archive and restore categories and tags of the current space. Category parent, order and income/expense applicability SHALL be explicit. Edits SHALL retain identities and validate hierarchy and existing classifications. Blank names and invalid scope SHALL fail without a partial write.

#### Scenario: Retained category and tag
- **WHEN** a person creates a category and tag, renames them and restarts
- **THEN** Settings shows the accepted names and states with the same identities
- **AND** an archived category is not offered for a new record and historical classification remains valid

#### Scenario: Category order
- **WHEN** a person reorders categories and restarts
- **THEN** Settings and the entry picker retain the same accepted order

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

### Requirement: Native reusable entry templates
The app SHALL manage named scoped templates and open a selected active template as an editable unsaved record with today's date and new operation identity. Archived or unavailable references SHALL require correction before saving. Selecting a template SHALL NOT commit financial effects.

A native template SHALL retain expense or income type, currency, optional account, category, tags, note and amount. Currency SHALL remain explicit when the amount is absent. Explicit entry preferences SHALL precede template defaults. A preferred account with a different currency SHALL NOT reinterpret a template amount; the draft SHALL require fresh monetary input and retain the original template context for inspection.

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
