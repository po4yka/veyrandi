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

### Requirement: Native payees and classification rules
The app SHALL manage scoped payees and ranked rules. Only active rules SHALL affect new draft suggestions. Lower rank SHALL win; equal-rank contradictory categories SHALL require a person choice. Rules SHALL NOT change accepted history without a separate explicit command.

#### Scenario: Rule in a new record
- **WHEN** a new record matches an active payee rule
- **THEN** the draft shows its category result before Save and existing records are unchanged

#### Scenario: Archive or conflict
- **WHEN** a matched rule is archived or equal-rank rules conflict
- **THEN** an archived rule contributes nothing and a conflict does not silently choose a category

### Requirement: Native reusable entry templates
The app SHALL manage named scoped templates and open a selected active template as an editable unsaved record with today's date and new operation identity. Archived or unavailable references SHALL require correction before saving. Selecting a template SHALL NOT commit financial effects.

#### Scenario: Reuse after restart
- **WHEN** a person saves a template, restarts and selects it
- **THEN** a new editable draft retains its defaults and no ledger event exists until Save

### Requirement: Native scoped Settings navigation
Settings SHALL group working commands by current space, person in the space and person across spaces. Catalog, defaults, appearance, privacy, interface, notification and local-data pages SHALL open inside its own navigation stack. Back SHALL return to Settings. Hidden mode SHALL mask saved private catalog content.

#### Scenario: Catalog page and Back
- **WHEN** a person opens Categories and tags from current-space Settings and returns
- **THEN** the same Settings stack and current space remain selected
