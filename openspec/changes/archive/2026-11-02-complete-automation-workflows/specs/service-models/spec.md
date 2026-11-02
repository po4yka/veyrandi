## ADDED Requirements

### Requirement: Mockup automation installation and bindings
The HTML artifact SHALL expose installation guidance, action schemas, source/trigger/model disclosure, synthetic validation, profile lifecycle, checkpoint reset, template sharing and explicit local rebinding without claiming system installation or activation. Entity resolution SHALL distinguish missing, deleted and inaccessible IDs without replacement.

#### Scenario: Install a profile
- **WHEN** a person selects an explicit book, account, category and reviewed policy and completes a synthetic test
- **THEN** the local profile can be activated, while system configuration remains user-reported and no ledger record is saved

#### Scenario: Rebind a template
- **WHEN** a template is imported or a bound account is removed
- **THEN** the profile remains inactive until explicit local rebinding and a new synthetic test

### Requirement: Mockup automation command review and recovery
The artifact SHALL expose typed entry, bounded queries and capture/composition results, read-only repeated review, replay identity, batch selection, version/access checks, active profile policy, supported modes, protected execution, interruption and eligible version-checked local undo. Rendering or an external model/trigger SHALL grant no write authority.

#### Scenario: Review and replay
- **WHEN** a reviewed EUR 8.00 expense is saved in a fresh EUR 1,000.00 account and the same operation is replayed
- **THEN** one expense exists and the account is EUR 992.00

#### Scenario: Blocked or interrupted write
- **WHEN** input or authority is missing, protected data is unavailable, or cancellation occurs before commit
- **THEN** no record is saved and a recoverable blocked, deferred or cancelled result is shown

#### Scenario: Unknown response
- **WHEN** commit completes before its response is lost
- **THEN** the original operation is resolved before retry and the ledger effect is not repeated

#### Scenario: Composition and planning
- **WHEN** selected capture rows or planning actions are reviewed
- **THEN** unresolved rows remain visible and planned/funding owner routes cannot silently create expenses

### Requirement: Mockup automation system handoff and delivery
The artifact SHALL expose user-selected launcher configuration and foreground URL run/edit handoffs with encoded limited input, pending identity validation, cancellation/error/unknown recovery, and separate scoped output creation and recipient delivery. It SHALL disclose selected fields and retained external copies, protect hidden or inaccessible data, and clear temporary files after consumption, cancellation or expiry.

#### Scenario: Return from a shortcut
- **WHEN** a matching callback returns success or no callback returns
- **THEN** the workflow return is unverified or unknown and only app-owned operation evidence can establish a saved record

#### Scenario: Export and deliver
- **WHEN** a selected report or retained statistical fact is reviewed and emitted to Shortcuts
- **THEN** the output retains scope and provenance, delivery needs a separate recipient approval, and unknown delivery is resolved before retry

#### Scenario: Protected output
- **WHEN** access is revoked or amounts are hidden before output confirmation
- **THEN** private output is withheld or redacted and no other book or unapproved field is disclosed
