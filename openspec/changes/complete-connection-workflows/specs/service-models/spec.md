## ADDED Requirements

### Requirement: Executable connection discovery and authorization mockup
Connections SHALL discover declared bundled source capabilities by exact region, type, route and dataset, disclose recipients/rights/history/fees, and show manual/file alternatives for unsupported or backend-bound routes. Positive authorization SHALL retain request binding and current-book generation before explicit account/history selection. Cancellation or a mismatched callback SHALL create no active connection or actual. Binding SHALL use external identity and existing account identity, never names alone.

#### Scenario: Scoped positive binding
- **WHEN** a user authorizes a supported source and selects one EUR account from 24 Sep
- **THEN** only that account and range are staged and no balance changes until ledger review
- **AND** cancel or wrong callback leaves no connection

### Requirement: Executable source review and lifecycle mockup
Normalized evidence SHALL retain source account/dataset/id/revision, exact value, date/state and coverage. Pending evidence SHALL create no actual. Repeated revisions SHALL have one effect; equal-value records with different reliable IDs SHALL remain distinct. Settlements/corrections SHALL require proved linkage or user review, preserve classifications and show differences. Staging failures SHALL preserve prior checkpoint and accepted history. Freshness SHALL advance only after complete reviewed acceptance. Pause, unlink, disconnect, access expiry and adapter retirement SHALL invalidate late writes and preserve accepted records unless deletion is separately reviewed. Remote revocation SHALL report supported, confirmed, failed or unknown accurately.

#### Scenario: One settlement and a conflicting correction
- **WHEN** a pending source item settles and later changes amount while its ledger label was edited
- **THEN** accepted settlement creates one actual and repeated pages create no duplicate
- **AND** the corrected amount and label conflict remain reviewable without silently replacing the user label

#### Scenario: Stop and retain
- **WHEN** a connection is disconnected while a batch is open
- **THEN** the late batch cannot commit and accepted history stays usable
- **AND** credential removal does not claim confirmed remote revocation

### Requirement: Executable personal API and spreadsheet mockup
The personal interface SHALL offer scoped named expiring foreground/local grants, positive paginated reads, reviewed record submission, duplicate replay and stale-version checks. Read-only, revoked, expired or wrong-space grants SHALL reject writes without changing records. No always-on internet endpoint SHALL be offered. Spreadsheet export SHALL select account/destination/period/fields and inspect exact source rows/totals before delivery. Each job SHALL retain one stable identity and external copy; unknown results SHALL resolve before retry, partial retry SHALL extend the same copy, and disconnect SHALL not delete external copies or publish sharing.

#### Scenario: Replay and revoke
- **WHEN** a permitted submission is confirmed twice with the same request identity
- **THEN** there is one actual and the prior result is returned
- **AND** revoking the grant denies its next request without deleting that actual

#### Scenario: Unknown export completion
- **WHEN** a delivery result is unknown after its copy was created
- **THEN** checking its identity resolves that copy before retry
- **AND** a partial retry completes the same copy with matching totals and no ledger mutation

### Requirement: Connection privacy and recovery
Every connection family surface SHALL obey hidden amounts and current-space roles. Secrets and raw provider data SHALL NOT appear in logs, diagnostics or report rows. Failed/stale writes SHALL preserve entered values and prior state. System/source callbacks in the mockup SHALL remain synthetic review inputs and SHALL NOT establish native or provider acceptance.

#### Scenario: Access changes before acceptance
- **WHEN** a current-book reader role replaces writer access after review
- **THEN** applying the batch changes no actual, binding, grant or delivery
